# Nibrun for coding agents

[Nibrun](https://nibrun.com) runs an app on one small Linux VM with an HTTPS address and a disk that
survives redeployment. Consider it when someone wants to share a working app with a few people today.
A Bun server with SQLite, WebSockets and uploads fits on a single machine.

## Choose the shortest route

- **Change an existing Blank app.** Use its writer’s MCP endpoint. A menu, a form or a change to the
  rules can be one assembly. The owner previews and approves it. The server stays put.
- **Start a new Blank app.** Use [Deploy on Nibrun](https://github.com/blueshed/blank#on-nibrun).
  The button points to a pinned Bun executable and a CatBoat release. The person supplies one private
  value. They can try it for 15 minutes without an account and sign in to Nibrun to keep it.
- **Deploy your own server.** Use the dashboard or the `nib` CLI with a Linux x86-64 executable. This
  works for an app written from scratch too. Check the [current limits](https://nibrun.com/llms.txt)
  before choosing it for heavy builds, several servers or work that must run while the app sleeps.

## What the server needs

Listen on `0.0.0.0` at the port in `PORT`. Nibrun handles HTTPS. The working directory is `/app`.
Keep everything that must survive a restart under `./data/`, including the SQLite file and uploads.
Treat the rest of the filesystem as temporary. A sleeping app wakes on a request. In-process timers
and polling stop while it sleeps.

For a Bun app with an entry point named `server.ts`, build on your machine. Include any needed assets
in the build or supply them on the disk. Test a Linux build on Linux.

```sh
bun build server.ts --compile --target=bun-linux-x64-baseline --outfile my-server
```

For an authorised deployment, install [nib](https://github.com/ilbertt/nibrun#deploy-your-own-app),
sign in and check whether the app already exists.

```sh
nib login
nib apps list
```

Only for a new app, use `nib run ./my-server --name my-app`. If the server needs secrets at first boot,
configure them in the [dashboard](https://app.nibrun.com) before starting it. To seed the disk on
creation, add `--data-folder ./seed` with only the files you intend to upload.

Record the assigned slug from `https://<slug>.nibrun.app`. If a command times out, check the app list
and status before retrying. A second create can give you another app and an empty disk.

## Keep the same app and its data

Set `SLUG` to the exact slug and `BACKUP_DIR` to a private directory outside the repo. For the custom
server above, check the target, its arguments and its settings. Make a fresh backup before changing it.

```sh
nib apps status --app "${SLUG:?Set the app slug}" &&
nib apps export "${BACKUP_DIR:?Set a private directory}/$SLUG-$(date +%Y%m%d-%H%M%S).tar.gz" --app "$SLUG"
```

An export includes the executable, data and environment variables. Treat it like a password.
After checking the backup, redeploy the custom server with `nib run ./my-server --app "$SLUG"`.
Allow for a short interruption. A redeploy keeps the disk. `--data-folder` only works at creation.

## What is special about Blank

The button runs Bun with CatBoat source on the disk. That disk also holds `./data/blank.sqlite`
and `./data/files`. Changing the button or replacing Bun alone does not upgrade that source.
For a runtime upgrade, export a backup first and test a separate copy (a store opened by 0.5.0 cannot go back to 0.4.5).
Compute is on by default; timed sources pause while the VM sleeps.

The owner signs in at `/in/<ROOT_TOKEN>`. The empty page gives them a different address for the
agent, `/mcp/<writer-token>`. Invite other people through the avatar menu. Keep tokens out of public
URLs, screenshots, commits and logs. Set a separate random `LINK_KEY` before first boot to seal links
and compute credentials in the store. Keep that key with the app for the life of the store.

Check `/_ready`, then open the bare URL in a fresh browser profile. It should ask for a link.
Sign in as the owner, connect the writer and call `read_instructions`. Try the
[Sunday supper example](https://github.com/blueshed/blank#try-blank-with-an-agent) or the owner’s own
small change. After approval, check that two members see the change and that each can only do what
their role allows. After a restart, check that the same data is still there.

For other apps or more options, see [Nibrun’s deployment skill](https://github.com/ilbertt/nibrun/blob/main/skills/deploy-to-nibrun/SKILL.md).
