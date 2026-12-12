<a href="https://github.com/blueshed/lightsail">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/blueshed/lightsail/v0.1.1/docs/artwork/lightsail-logo-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/blueshed/lightsail/v0.1.1/docs/artwork/lightsail-logo-light.svg" />
    <img alt="lightsail" src="https://raw.githubusercontent.com/blueshed/lightsail/v0.1.1/docs/artwork/lightsail-logo-light.svg" width="192" height="54" />
  </picture>
</a>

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

[![Deploy on Railway](https://railway.com/button.svg)](https://railway.com/deploy/blank-template?referralCode=trvYvZ)

The button makes blank in your own Railway account (a new account starts with a free trial), with a store of its
own on a volume, and its own secrets. Production says no link at the start: when it is deployed, open the
service's **Variables** in Railway, copy `ROOT_TOKEN`, and go to `https://<its domain>/in/<ROOT_TOKEN>`. The page
shows Claude's way in from there.

`railway.md` is the template's overview on Railway; a change to it is sent with
`railway templates update blank-template --readme-file railway.md`.

What blank is, and how an app grows in it, is lightsail's
[specification](https://github.com/blueshed/lightsail/blob/main/docs/spec.md).

---

<a href="https://www.blueshed.co.uk"><img alt="blueshed" src="https://www.blueshed.co.uk/static/images/mark.svg" width="48" height="48" /></a>

Made by [blueshed.co.uk](https://www.blueshed.co.uk), under the [MIT licence](LICENSE).
