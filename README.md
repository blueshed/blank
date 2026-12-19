<a href="https://github.com/blueshed/catboat">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/blueshed/catboat/v0.4.4/docs/artwork/catboat-logo-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/blueshed/catboat/v0.4.4/docs/artwork/catboat-logo-light.svg" />
    <img alt="catboat" src="https://raw.githubusercontent.com/blueshed/catboat/v0.4.4/docs/artwork/catboat-logo-light.svg" width="192" height="54" />
  </picture>
</a>

# blank

A blank page on [catboat](https://github.com/blueshed/catboat): a store with nothing in it but who's in, and
a door for an agent. An app grows in it by assemblies, each written by an agent through the door, tried on a copy
of the store, and made everyone's only when you approve it.

## On your own machine

```bash
bun create blueshed/blank my-app
cd my-app
bun run dev
```

Open the link it says, to sign in as the first member. The page is blank, but for the command that gives Claude
its way in: copy it, run it where you run Claude, and ask Claude what it can make here. It says, and asks what you
want. Each change it writes waits at the top right of the page: **Preview** shows it running on a copy of the store,
and **Approve** makes it live.

The store is `blank.sqlite`, and the files people keep are in `files/`, here, unless `.env` says where
(`.env.example` says each setting).

## On Railway

[![Deploy on Railway](https://railway.com/button.svg)](https://railway.com/deploy/blank-template?referralCode=trvYvZ)

The button makes blank in your own Railway account (a new account starts with a free trial), with a store of its
own on a volume, and its own secrets. Production says no link at the start: when it is deployed, open the
service's **Variables** in Railway, copy `ROOT_TOKEN`, and go to `https://<its domain>/in/<ROOT_TOKEN>`. The page
shows Claude's way in from there.

`railway.md` is the template's overview on Railway; a change to it is sent with
`railway templates update blank-template --readme-file railway.md`.

## On Google Cloud

Ask your coding agent (with `gcloud` signed in) to deploy `blueshed/blank` to Google Cloud Run, or run one command:

```bash
./gcp/deploy.sh --project my-blank-app --create-project --region europe-west2
```

It creates the project, links billing, provisions a private Google Cloud Storage bucket (in-memory SQLite snapshots
with cooperative revision lease handoff, plus keyless uploaded files), a least-privilege service account, and
Secret Manager tokens — then builds via Cloud Build, deploys Cloud Run, and opens your browser straight into your
signed-in blank page (with no tokens printed and no Cloud Console clicks). See [google.md](google.md) for the full
agent prompt, updates, and optional Google Sign-In (`AUTH=catboat/google`).

What blank is, and how an app grows in it, is catboat's
[specification](https://github.com/blueshed/catboat/blob/main/docs/spec.md).

Blank's version is the catboat it is on, and both move together: what each brings is catboat's
[CHANGELOG](https://github.com/blueshed/catboat/blob/main/CHANGELOG.md). A deploy from the Railway template is told
when a new one is pushed here, and takes it when its owner applies the update; its store, on its volume, is kept.

---

<a href="https://www.blueshed.co.uk"><img alt="blueshed" src="https://www.blueshed.co.uk/static/images/mark.svg" width="48" height="48" /></a>

Made by [blueshed.co.uk](https://www.blueshed.co.uk), under the [MIT licence](LICENSE).
