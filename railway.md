# Deploy and Host blank on Railway

blank is a page with nothing on it yet, made on [catboat](https://github.com/blueshed/catboat) (Bun and SQLite). Give Claude its way in, and ask it what it can make: a shopping list, a task board, whatever you need. Each change Claude writes waits on the page for you to try on a copy, and to approve.

## About Hosting blank

Railway runs [blueshed/blank](https://github.com/blueshed/blank) as one Bun service. It generates your
secrets and keeps your SQLite store and uploads on a volume at `/data`. Compute (per-member cells, formulas and
sources) is on by default; on the Free plan the service sleeps when idle (pausing timed sources) and wakes on the next
visit. Copy your store before updating across major/minor releases (a store opened by 0.5.0 cannot go back to 0.4.5).

### First sign-in

1. Sign in to Railway and click **Deploy**. Leave the variables as they are.
2. Once the service is running, open **blank → Variables** and copy the value of `ROOT_TOKEN`.
3. Open the service’s public domain. In the address bar, put `/in/` after the domain, paste the
   token after it and press Enter. This signs you in as the first member.

Keep that link private. Blank shows you a separate command to give Claude access. Use the avatar
menu to invite other people.

## Common Use Cases

- A small app for a household or a team, grown by asking Claude for it
- Trying catboat, and how an agent changes a running app that a person approves
- A starting point to eject into a repo of your own and build on

## Dependencies for blank Hosting

- Bun, which Railway builds from the repo's `package.json`
- A volume at `/data` for the store and its files

### Deployment Dependencies

- [catboat](https://github.com/blueshed/catboat), at the version the repo pins
- [Claude](https://claude.com/claude-code), or another agent that speaks MCP, to make changes

### Implementation Details

| Variable       | Value                | What it is                                |
| -------------- | -------------------- | ----------------------------------------- |
| `ROOT_TOKEN`   | `${{secret(32)}}`    | the first member's link: `/in/ROOT_TOKEN` |
| `WRITER_TOKEN` | `${{secret(32)}}`    | the agent's door: `/mcp/WRITER_TOKEN`     |
| `LINK_KEY`     | `${{secret(32)}}`    | seals the links and compute credentials kept in the store |
| `BLANK`        | `/data/blank.sqlite` | the store, on the volume                  |
| `FILES`        | `/data/files`        | the files people keep, on the volume      |
| `TRAIL`        | _(unset)_            | optional; set `1` to record writes in the audit trail (not in the template form) |
| `NODE_ENV`     | `production`         | no default tokens, no link printed        |

## Why Deploy blank on Railway?

<!-- Recommended: Keep this section as shown below -->

Railway is a singular platform to deploy your infrastructure stack. Railway will host your infrastructure so you don't have to deal with configuration, while allowing you to vertically and horizontally scale it.

By deploying blank on Railway, you are one step closer to supporting a complete full-stack application with minimal burden. Host your servers, databases, AI agents, and more on Railway.
<!-- End recommended section -->
