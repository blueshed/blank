// Blank, started: `bun run dev` on your own machine, `bun run start` where it is served. Its store and the files
// people keep are here, unless BLANK and FILES say where (`.env.example`). On your own machine it says the first
// member's link, and the door of the agent's link that writes the page.
import { dev, ROOT } from "lightsail/app";
import { blank } from "lightsail/blank";
import { folder } from "lightsail/files";

const { server, writer } = blank(
  process.env.BLANK ?? "blank.sqlite",
  Number(process.env.PORT ?? 3433),
  undefined,
  folder(process.env.FILES ?? "files"),
);
const at = String(server.url).replace(/\/$/, "");
console.log(dev ? `${at}/in/${ROOT}\n${at}${writer}` : at);
