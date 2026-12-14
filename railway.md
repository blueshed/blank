# Deploy and Host blank on Railway

blank is a page with nothing on it yet, made on [catboat](https://github.com/blueshed/catboat) (Bun and SQLite). Give Claude its way in, and ask it what it can make: a shopping list, a task board, whatever you need. Each change Claude writes waits on the page for you to try on a copy, and to approve.

## About Hosting blank

The template runs one Bun service from [blueshed/blank](https://github.com/blueshed/blank), with a volume at `/data` that holds its store (one SQLite file) and the files people keep. Each deploy makes its own sign-in token, agent token and link key. Production prints no link, so to sign in: open the service's **Variables**, copy `ROOT_TOKEN`, and go to `https://YOUR-DOMAIN/in/ROOT_TOKEN`, putting in your domain and that token. The page then shows the command that gives Claude its door. On the Free plan the service sleeps when idle and wakes on the next visit.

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
| `LINK_KEY`     | `${{secret(32)}}`    | seals the links kept in the store         |
| `BLANK`        | `/data/blank.sqlite` | the store, on the volume                  |
| `FILES`        | `/data/files`        | the files people keep, on the volume      |
| `TRAIL`        | _(unset)_            | set `1` to record writes in the audit trail |
| `NODE_ENV`     | `production`         | no default tokens, no link printed        |

## Why Deploy blank on Railway?

<!-- Recommended: Keep this section as shown below -->

Railway is a singular platform to deploy your infrastructure stack. Railway will host your infrastructure so you don't have to deal with configuration, while allowing you to vertically and horizontally scale it.

By deploying blank on Railway, you are one step closer to supporting a complete full-stack application with minimal burden. Host your servers, databases, AI agents, and more on Railway.
<!-- End recommended section -->
