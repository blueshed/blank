<a href="https://github.com/blueshed/catboat">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/blueshed/catboat/v0.5.0/docs/artwork/catboat-logo-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/blueshed/catboat/v0.5.0/docs/artwork/catboat-logo-light.svg" />
    <img alt="catboat" src="https://raw.githubusercontent.com/blueshed/catboat/v0.5.0/docs/artwork/catboat-logo-light.svg" width="192" height="54" />
  </picture>
</a>

# blank

A blank page on [catboat](https://github.com/blueshed/catboat): a store with nothing in it but who's in, and
a door for an agent. An app grows in it by assemblies, each written by an agent through the door, tried on a copy
of the store, and made everyone's only when you approve it.

## Try blank with an agent

Open your existing blank or start one [on your machine](#on-your-own-machine). To try it without a
hosting account, use [Nibrun in a browser](#on-nibrun) or [Railway from a terminal](#railway-without-an-account).
On a new blank, run the command it shows for Claude Code or give your MCP client the private `/mcp/…`
address in that command. Keep your own `/in/…` link private.

Try asking for one change.

> We’re having Sunday supper. Put lemon tart and sourdough on the menu. Either of us can offer
> to bring a dish. Show us both who’s bringing it. Only the person who offered can give it up.

Open **Preview** and choose the tart. You’re trying a copy. When you **Approve**, the menu goes live
and the choice you made in Preview disappears. Invite a second member from your avatar menu and open
their link in a separate browser profile. Choose the tart again. Both menus should show your name
immediately. Now ask the agent to add “What I’m bringing” for each of you, keeping your choices.

**For the agent.** Call `read_instructions` through the writer’s MCP endpoint. Read `code` and
`assemblies`, then call `read_instructions` with `{"name":"modelling"}` before designing the change.
Submit one assembly, check its test result and leave approval to the owner.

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

[![Deploy on Railway](https://railway.com/button.svg)](https://railway.com/new/template/blank-template?referralCode=trvYvZ)

Railway generates your secrets and keeps your SQLite store and uploads on a volume.
[A new account starts with a free trial](https://docs.railway.com/pricing/free-plan).

1. Sign in to Railway and click **Deploy**. Leave the variables as they are.
2. Once the service is running, open **blank → Variables** and copy the value of `ROOT_TOKEN`.
3. Open the service’s public domain. In the address bar, put `/in/` after the domain, paste the
   token after it and press Enter. This signs you in as the first member.

Keep that link private. Blank shows you a separate command to give Claude access. Use the avatar
menu to invite other people.

<!-- To update the Railway listing from this repo, run
railway templates update blank-template --readme-file railway.md
-->

### Railway without an account

From a terminal with an SSH key, run `ssh railway.new`. [Railway](https://railway.com/free-vm) gives
you 60 minutes to build on a temporary Linux VM, a preview URL and a private claim link. You install
blank yourself. The button above deploys the template and requires a Railway account.

**Open the SSH connection from the same public IP as the browser.** Until you claim the VM, only that
IP can reach the preview. If your agent runs elsewhere, start the trial from your own terminal.

In the VM, use Node and npx to start a fresh blank on Railway’s `$PORT`. Run this once.

```sh
npx --yes bun@1.5.0 create blueshed/blank supper &&
cd supper &&
node -e '
  const { randomBytes } = require("node:crypto")
  const keys = ["ROOT_TOKEN", "WRITER_TOKEN", "LINK_KEY"]
  const lines = keys.map(key => key + "=" + randomBytes(24).toString("hex"))
  require("node:fs").writeFileSync(".env", lines.join("\n") + "\n", { flag: "wx", mode: 0o600 })
' &&
npx --yes bun@1.5.0 run start
```

Keep the server running. In a second terminal, reconnect with the same SSH key and open
`supper/.env` privately. Append `/in/` and the value of `ROOT_TOKEN` to the preview URL to sign in.
An agent in the VM can use `http://127.0.0.1:$PORT/mcp/<WRITER_TOKEN>` with the port and writer token
filled in. [Try the supper example](#try-blank-with-an-agent).

To keep the VM, its files and its URL, use the claim link and sign up within 24 hours after the
build window closes. Claiming makes the URL reachable from other networks. Railway deletes unclaimed
VMs and their files. To restart, run `npx --yes bun@1.5.0 run start` inside `supper` with the original
`.env`. Keep it private and keep the same `LINK_KEY` for the life of the store.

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

## On Nibrun

[![Deploy on Nibrun](https://nibrun.com/button.svg)](https://app.nibrun.com/deploy?name=blank&binary=https://github.com/oven-sh/bun/releases/download/bun-v1.5.0/bun-linux-x64-baseline.zip&sha256=95e57eecbe15d4570b0353bad0e9eee33656c8a4e533aee867781adbe2da701d&initial-data=https://github.com/blueshed/catboat/archive/refs/tags/v0.5.0.tar.gz&arg=--smol&arg=./data/catboat-0.5.0/examples/blank/main.ts&env=ROOT_TOKEN&env=NODE_ENV=production&env=BLANK=./data/blank.sqlite&env=FILES=./data/files)

Try blank for 15 minutes without an account. Sign in to Nibrun to keep it.
See [Nibrun for coding agents](NIBRUN.md) for the disk, backups and redeployments.

1. Use your password manager to generate and save 32 random letters and digits. Paste them into
   `ROOT_TOKEN`, the one empty field. To seal sign-in links in the store, add a separate random
   `LINK_KEY` under **Environment variables** and keep it for the life of the store.
2. Click **Deploy blank**. Nibrun fetches Bun and blank for you.
3. Add `/in/` and your saved token to the address Nibrun gives you, like
   `https://<your-app>.nibrun.app/in/<ROOT_TOKEN>`. Open that private link to sign in as the first
   member. Invite others from your avatar menu.

The app's disk holds this version of blank, your SQLite store and uploads. Changing the button
only affects new apps. Keep exports private.

What blank is, and how an app grows in it, is catboat's
[specification](https://github.com/blueshed/catboat/blob/main/docs/spec.md).

Blank's version is the catboat it is on, and both move together: what each brings is catboat's
[CHANGELOG](https://github.com/blueshed/catboat/blob/main/CHANGELOG.md). Copy your store before updating — a store opened by 0.5.0 cannot go back to 0.4.5. A deploy from the Railway template is told
when a new one is pushed here, and takes it when its owner applies the update; its store, on its volume, is kept.

---

<a href="https://www.blueshed.co.uk"><img alt="blueshed" src="https://www.blueshed.co.uk/static/images/mark.svg" width="48" height="48" /></a>

Made by [blueshed.co.uk](https://www.blueshed.co.uk), under the [MIT licence](LICENSE).
