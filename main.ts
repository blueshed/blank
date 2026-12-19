// Blank, started: `bun run dev` on your own machine, `bun run start` where it is served. Its store and the files
// people keep are here, unless BLANK and FILES say where, or GCS_BUCKET names a Google Cloud Storage bucket
// (`.env.example`). On your own machine it says the first member's link, and the door of the agent's link that
// writes the page.
import { dev, ROOT } from "catboat/app";
import { blank, blankSnapshot } from "catboat/blank";
import { folder } from "catboat/files";
import { gcsFileStore, gcsObjectStore } from "catboat/snapshot";

const port = Number(process.env.PORT ?? 3433);
const bucket = process.env.GCS_BUCKET?.trim();
const rawPrefix = process.env.GCS_PREFIX?.trim().replace(/^\/+|\/+$/g, "");
const prefix = rawPrefix ? `${rawPrefix}/` : "";
const { server, writer } = bucket
  ? await blankSnapshot(gcsObjectStore({ bucket, prefix: `${prefix}store/` }), {
      port,
      store: gcsFileStore({ bucket, prefix: `${prefix}files/` }),
    })
  : blank(process.env.BLANK ?? "blank.sqlite", {
      port,
      store: folder(process.env.FILES ?? "files"),
    });
const at = String(server.url).replace(/\/$/, "");
console.log(dev ? `${at}/in/${ROOT}\n${at}${writer}` : at);
