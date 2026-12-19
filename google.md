# Deploy and Host blank on Google Cloud Run

blank is a page with nothing on it yet, made on [catboat](https://github.com/blueshed/catboat) (Bun and SQLite). Give Claude its way in, and ask it what it can make: a shopping list, a task board, whatever you need. Each change Claude writes waits on the page for you to preview on a copy, and to approve.

## About Hosting blank on Cloud Run

Cloud Run containers have no persistent local volume, so blank runs SQLite in memory backed by a private **Google Cloud Storage** bucket (`catboat/snapshot`) with exclusive lease fencing (`store.lease`), atomic commit-before-publish snapshots (`store/store.sqlite`), and keyless GCS file storage (`files/`).

Clicking the **Run on Google Cloud** button opens Cloud Shell, asks for your **Project** and **Region**, builds `gcp/Dockerfile` (leaving Railway's `package.json` build untouched), and runs `gcp/setup.sh` to provision:

- A private GCS bucket (`gs://<project>-<service>-data`) in the same region, with uniform bucket-level access and public access prevention
- A dedicated runtime service account (`<service>-run@<project>.iam.gserviceaccount.com`) granted only `roles/storage.objectUser` on that bucket and `roles/secretmanager.secretAccessor` on its three secrets — **no static API keys or JSON key files**
- Three URL-safe secrets in **Secret Manager**: `<service>-root-token` (`ROOT_TOKEN`), `<service>-writer-token` (`WRITER_TOKEN`), and `<service>-link-key` (`LINK_KEY`)
- One Cloud Run service with `--max-instances=1`, `--no-use-http2` (for WebSockets), and `/_ready` startup and liveness probes

## Signing in after deploy

Production prints no link at startup. To sign in as the first member:

1. Open **Secret Manager** in Google Cloud Console and copy the latest value of `blank-root-token` (or run `gcloud secrets versions access latest --secret=blank-root-token --project=<PROJECT_ID>`).
2. Open `https://<your-service-url>/in/<ROOT_TOKEN>`.

The page then shows the command that gives Claude its MCP door.

## Updating an existing deploy

Clicking the **Run on Google Cloud** button again against the same project and region rebuilds the container image and rolls out a new revision while keeping your GCS bucket, service account, and Secret Manager tokens intact. The new revision cooperatively hands off `store.lease` from the warm predecessor so your store and assemblies survive the rollout without downtime.

## Optional: Google Sign-In (`AUTH=catboat/google`)

By default, blank deploys in link mode (matching Railway). To switch to Google Sign-In later:

1. Create an OAuth 2.0 Web Client in Google Cloud Console with authorised redirect URI `https://<your-service-url>/auth/google/callback`.
2. Store the client secret in Secret Manager and update the Cloud Run service with `AUTH=catboat/google`, `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET` (and optional `GOOGLE_HD` to restrict to one Workspace domain).

## Environment variables

| Variable       | Value                                 | What it is                                                             |
| -------------- | ------------------------------------- | ---------------------------------------------------------------------- |
| `GCS_BUCKET`   | `<project>-blank-data`                | GCS bucket holding `store/store.sqlite`, `store/store.lease`, `files/` |
| `GCS_PREFIX`   | _(unset)_                             | optional object key prefix (lets one bucket host multiple apps)        |
| `ROOT_TOKEN`   | Secret Manager (`blank-root-token`)   | the first member's link: `/in/<ROOT_TOKEN>`                            |
| `WRITER_TOKEN` | Secret Manager (`blank-writer-token`) | the agent's door: `/mcp/<WRITER_TOKEN>`                                |
| `LINK_KEY`     | Secret Manager (`blank-link-key`)     | seals the links kept in the store                                      |
| `TRAIL`        | _(unset)_                             | set `1` to record writes in the audit trail                            |
| `NODE_ENV`     | `production`                          | no default tokens, no link printed                                     |

## Testing GCS mode locally

You can run blank locally against a real GCS bucket without downloading any service-account key file:

```bash
gcloud auth application-default login
GCS_BUCKET=my-test-bucket bun run dev
```

Or run completely offline against a local GCS emulator by setting `STORAGE_EMULATOR_HOST=http://127.0.0.1:4443` and `GCS_BUCKET=local`.
