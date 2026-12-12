# blank

A blank page on [lightsail](https://github.com/blueshed/lightsail): a store with nothing in it but who's in, and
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
want. Each change it writes waits at the top right of the page: **Try** shows it running on a copy of the store,
and **Approve** makes it everyone's.

The store is `blank.sqlite`, and the files people keep are in `files/`, here, unless `.env` says where
(`.env.example` says each setting).

## On Railway

Deploy it with the template, and it runs with a store of its own on a volume. Production says no link at the
start: open the service's **Variables** in Railway, copy `ROOT_TOKEN`, and go to
`https://<its domain>/in/<ROOT_TOKEN>`. The page shows Claude's way in from there.

What blank is, and how an app grows in it, is lightsail's
[specification](https://github.com/blueshed/lightsail/blob/main/docs/spec.md).
