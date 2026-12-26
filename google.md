# Deploy and Host blank on Google Cloud Run

blank is a page with nothing on it yet, made on [catboat](https://github.com/blueshed/catboat) (Bun and SQLite). Give Claude or another MCP agent its way in, and ask it what it can make: a shopping list, a task board, whatever you need. Each change it writes waits on the page for you to preview on a copy, and to approve.

## About Hosting blank on Cloud Run

Cloud Run containers have no persistent local volume, so blank runs SQLite in memory backed by a private **Google Cloud Storage** bucket (`catboat/snapshot`) with exclusive lease fencing (`store.lease`), cooperative revision handoff (`K_REVISION`), atomic commit-before-publish snapshots (`store/store.sqlite`), and keyless GCS file storage (`files/`).

## Deploy with your agent (recommended)

Google Cloud's console and Cloud Run Button wizard make creating a fresh project and linking billing awkward. The easiest way to deploy blank on Google Cloud — with **zero Cloud Console clicks** and **zero secrets copied by hand** — is to let your coding agent run the deploy script with `gcloud`.

### Prerequisites

- An active Google Cloud account with billing set up (for example, the same Google billing account used for Gemini)
- The `gcloud` CLI signed in (`gcloud auth login`), or a Google Cloud plugin enabled in your agent

### Ask your agent

Clone or open [blueshed/blank](https://github.com/blueshed/blank) (or run `bun create blueshed/blank my-app`) and ask your agent:

> Deploy this blank app to Google Cloud Run in a new project in `europe-west2` using my active billing account, and open the sign-in link in my browser when it's ready.

Your agent can run `./gcp/deploy.sh` (or the equivalent `gcloud` commands step by step):

```bash
./gcp/deploy.sh --project my-blank-app --create-project --region europe-west2
```

In roughly two minutes, that single flow:

1. Creates the GCP project and links your active billing account (if you have more than one open billing account, it lists them and asks for `--billing-account <ID>`)
2. Enables Cloud Run, Cloud Build, Artifact Registry, Cloud Storage, Secret Manager, and IAM
3. Creates a private GCS bucket (`gs://<project>-<service>-data`) in the same region with uniform bucket-level access and public access prevention
4. Creates a dedicated runtime service account (`<service>-run@<project>.iam.gserviceaccount.com`) granted only `roles/storage.objectUser` on that bucket and `roles/secretmanager.secretAccessor` on its three secrets — **no static API keys or JSON key files**
5. Generates three URL-safe secrets in **Secret Manager**: `<service>-root-token` (`ROOT_TOKEN`), `<service>-writer-token` (`WRITER_TOKEN`), and `<service>-link-key` (`LINK_KEY`)
6. Builds `gcp/Dockerfile` remotely via Cloud Build (keeping the repository root free of a `Dockerfile` so Railway's `package.json` build stays untouched)
7. Deploys Cloud Run with `--max-instances=1`, `--no-use-http2` (for WebSockets), and `/_ready` startup and liveness probes
8. Runs `./gcp/setup.sh open` to read `<service>-root-token` directly inside the shell and open `https://<service-url>/in/<ROOT_TOKEN>` in your browser — **without printing the token into the agent's transcript or terminal**

Your browser opens directly onto your live blank page, already signed in as the first member (`/in/<ROOT_TOKEN>` sets the session cookie and redirects to `/`). Copy the MCP command shown on the page and paste it back to your agent — from there, you own the Root session that clicks **Approve**, and the agent works through its scoped MCP door.

## Signing in later (or from a headless terminal)

Production prints no link at startup. To re-open your signed-in page on your machine without visiting the Console:

```bash
GOOGLE_CLOUD_PROJECT=<PROJECT_ID> GOOGLE_CLOUD_REGION=<REGION> ./gcp/setup.sh open
```

If you deployed from a headless environment (such as Cloud Shell or a remote container with no local browser), run this one-liner on your own machine:

```bash
open "https://<your-service-url>/in/$(gcloud secrets versions access latest --secret=blank-root-token --project=<PROJECT_ID> --quiet)"
```

Or copy the latest value of `blank-root-token` from Secret Manager in Google Cloud Console and visit `https://<your-service-url>/in/<ROOT_TOKEN>`.

## Updating an existing deploy

Re-run `./gcp/deploy.sh` against the same project and region (without `--create-project`):

```bash
./gcp/deploy.sh --project my-blank-app --region europe-west2 --no-open
```

It rebuilds the container image and rolls out a new Cloud Run revision while keeping your GCS bucket, service account, and Secret Manager tokens intact. Copy `store/store.sqlite` before updating across minor releases (a store opened by 0.5.0 cannot go back to 0.4.5). The new revision requests a cooperative `store.lease` handoff from the warm predecessor, loads `store/store.sqlite` from GCS, and open browser tabs reconnect automatically with your store, assemblies, and uploaded files preserved. Compute is on by default; timed sources do not run while Cloud Run is scaled to zero.

## Optional: Google Sign-In (`AUTH=catboat/google`)

By default, blank deploys in link mode (matching Railway). `catboat/google` requests only `scope: "openid"` and binds members to Google's opaque account ID (`sub`) — no email addresses are ever entered or stored. You still invite members by name and send them a one-time `/in/<link>`; opening it binds their Google account, retires the link, and lets them sign in directly at `/sign-in` thereafter.

To enable Google Sign-In on a deployed Cloud Run service:

1. **Configure the OAuth consent screen** at `https://console.cloud.google.com/auth/overview?project=<PROJECT_ID>` (choose **External**; because blank only requests `openid`, clicking **Publish app** requires no Google verification review, or you can add yourself under **Test users** while testing).
2. **Create an OAuth 2.0 Web Client** at `https://console.cloud.google.com/auth/clients/create?project=<PROJECT_ID>` with application type **Web application** and authorised redirect URI `https://<your-canonical-service-url>/auth/google/callback` (use the deterministic `https://<service>-<project-number>.<region>.run.app` URL printed by Cloud Run).
3. **Store the client secret in Secret Manager, grant the runtime service account access, and update Cloud Run:**

```bash
printf '%s' '<GOOGLE_CLIENT_SECRET>' | gcloud secrets create blank-google-client-secret \
  --project=<PROJECT_ID> --replication-policy=automatic --data-file=- --quiet
gcloud secrets add-iam-policy-binding blank-google-client-secret \
  --project=<PROJECT_ID> \
  --member=serviceAccount:blank-run@<PROJECT_ID>.iam.gserviceaccount.com \
  --role=roles/secretmanager.secretAccessor --quiet
gcloud run services update blank \
  --project=<PROJECT_ID> --region=<REGION> \
  --update-env-vars="AUTH=catboat/google,GOOGLE_CLIENT_ID=<GOOGLE_CLIENT_ID>" \
  --update-secrets="GOOGLE_CLIENT_SECRET=blank-google-client-secret:latest" --quiet
```

*(Add `GOOGLE_HD=example.com` to `--update-env-vars` to restrict sign-ins to a single Google Workspace domain.)*

4. Run `GOOGLE_CLOUD_PROJECT=<PROJECT_ID> GOOGLE_CLOUD_REGION=<REGION> ./gcp/setup.sh open` once to open `/in/<ROOT_TOKEN>` and bind your Google account to Root. Once a store starts in account mode, catboat locks it to account mode so it cannot accidentally fall back to link mode.

## Cost and free tier

Unlike Railway's no-card trial, Google Cloud requires a billing account on file before enabling Cloud Run and Cloud Build. Because Cloud Run scales to zero when idle and GCS has no fixed 0.5 GB volume cap, a small family or team blank deployment typically sits within the free tier or costs pennies per month.

## Environment variables

| Variable       | Value                                 | What it is                                                             |
| -------------- | ------------------------------------- | ---------------------------------------------------------------------- |
| `GCS_BUCKET`   | `<project>-blank-data`                | GCS bucket holding `store/store.sqlite`, `store/store.lease`, `files/` |
| `GCS_PREFIX`   | _(unset)_                             | optional object key prefix (lets one bucket host multiple apps)        |
| `ROOT_TOKEN`   | Secret Manager (`blank-root-token`)   | the first member's link: `/in/<ROOT_TOKEN>`                            |
| `WRITER_TOKEN` | Secret Manager (`blank-writer-token`) | the agent's door: `/mcp/<WRITER_TOKEN>`                                |
| `LINK_KEY`     | Secret Manager (`blank-link-key`)     | seals the links and compute credentials kept in the store              |
| `TRAIL`        | _(unset)_                             | set `1` to record writes in the audit trail                            |
| `NODE_ENV`     | `production`                          | no default tokens, no link printed                                     |

## Testing GCS mode locally

You can run blank locally against a real GCS bucket without downloading any service-account key file:

```bash
gcloud auth application-default login
GCS_BUCKET=my-test-bucket bun run dev
```

Or run completely offline against a local GCS emulator by setting `STORAGE_EMULATOR_HOST=http://127.0.0.1:4443` and `GCS_BUCKET=local`.

## Cloud Run Button (`app.json`)

The repository also includes `app.json` for Google's [Run on Google Cloud](https://deploy.cloud.run?git_repo=https://github.com/blueshed/blank) button if you already have a GCP project with billing linked and prefer deploying inside Cloud Shell. Because Google's Cloud Run Button wizard does not create a new project inline (pressing `Ctrl-C` redirects to the Console billing page), `./gcp/deploy.sh` or an agent with `gcloud` is the recommended path.
