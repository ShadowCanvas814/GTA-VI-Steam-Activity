// Runs before every build. Resolves each link in artwork.config.json to an image,
// downloads it, and embeds it into frontend/artwork.generated.ts as a data URI.
// Priority per kind: 1) local file artwork/<kind>.(png|jpg|jpeg|webp|gif)
//                    2) direct image URL  3) SteamGridDB page URL (reads og:image)
// It never fails the build: anything it can't get is left empty (and reported).
import { readFileSync, writeFileSync, existsSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const KINDS = ["hero", "grid", "logo", "icon"];
const MAX_SCREENSHOTS = 8;
const EXTS = ["png", "jpg", "jpeg", "webp", "gif"];
const MIME = { png: "image/png", jpg: "image/jpeg", jpeg: "image/jpeg", webp: "image/webp", gif: "image/gif" };
const UA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36";
const IMG_RE = /https?:\/\/[a-z0-9.-]*steamgriddb\.com\/[^"'\s<>)]+?\.(?:png|jpe?g|webp|gif)/gi;

export function extractImageUrl(html) {
  const og = html.match(/<meta[^>]+property=["']og:image["'][^>]+content=["']([^"']+)["']/i)
          || html.match(/<meta[^>]+content=["']([^"']+)["'][^>]+property=["']og:image["']/i);
  if (og) return og[1].replace(/&amp;/g, "&");
  const all = html.match(IMG_RE) || [];
  // prefer full-size assets over thumbs
  return all.find((u) => !/\/thumb\//i.test(u)) || all[0] || null;
}

async function download(url) {
  const r = await fetch(url, { headers: { "User-Agent": UA, Accept: "image/*,*/*" } });
  if (!r.ok) throw new Error(`HTTP ${r.status} for ${url}`);
  const buf = Buffer.from(await r.arrayBuffer());
  let mime = (r.headers.get("content-type") || "").split(";")[0];
  if (!mime.startsWith("image/")) {
    const ext = (url.split("?")[0].match(/\.(\w+)$/) || [])[1]?.toLowerCase();
    mime = MIME[ext] || "image/png";
  }
  return `data:${mime};base64,${buf.toString("base64")}`;
}

async function resolve(kind, link) {
  for (const ext of EXTS) {
    const p = join(root, "artwork", `${kind}.${ext}`);
    if (existsSync(p)) return `data:${MIME[ext]};base64,${readFileSync(p).toString("base64")}`;
  }
  if (!link) return "";
  if (/\.(png|jpe?g|webp|gif)(\?.*)?$/i.test(link)) return download(link);
  const page = await fetch(link, { headers: { "User-Agent": UA, Accept: "text/html" } });
  if (!page.ok) throw new Error(`page HTTP ${page.status}`);
  const img = extractImageUrl(await page.text());
  if (!img) throw new Error("no image found on page");
  return download(img);
}

/**
 * Store page screenshots. Priority per slot, same spirit as resolve() above:
 *   1) local files artwork/screenshot1.<ext> .. artwork/screenshot{MAX_SCREENSHOTS}.<ext>, in order
 *   2) remaining links from artwork.config.json's "screenshots" array, in order, until the cap is reached
 * Never fails the build: a screenshot that can't be resolved is skipped, not retried as another kind.
 */
async function resolveScreenshots(links) {
  const shots = [];
  for (let i = 1; i <= MAX_SCREENSHOTS; i++) {
    for (const ext of EXTS) {
      const p = join(root, "artwork", `screenshot${i}.${ext}`);
      if (existsSync(p)) {
        shots.push(`data:${MIME[ext]};base64,${readFileSync(p).toString("base64")}`);
        break;
      }
    }
  }
  const list = Array.isArray(links) ? links : [];
  for (const link of list) {
    if (shots.length >= MAX_SCREENSHOTS) break;
    if (!link) continue;
    try {
      const uri = /\.(png|jpe?g|webp|gif)(\?.*)?$/i.test(link)
        ? await download(link)
        : await (async () => {
            const page = await fetch(link, { headers: { "User-Agent": UA, Accept: "text/html" } });
            if (!page.ok) throw new Error(`page HTTP ${page.status}`);
            const img = extractImageUrl(await page.text());
            if (!img) throw new Error("no image found on page");
            return download(img);
          })();
      shots.push(uri);
    } catch (e) {
      console.warn(`[artwork] screenshot (${link}): FAILED (${e.message}). Save it as artwork/screenshot${shots.length + 1}.png instead.`);
    }
  }
  return shots;
}

async function main() {
  const cfg = JSON.parse(readFileSync(join(root, "artwork.config.json"), "utf8"));
  const out = {};
  for (const kind of KINDS) {
    try {
      out[kind] = await resolve(kind, cfg[kind]);
      console.log(out[kind] ? `[artwork] ${kind}: ok (${Math.round(out[kind].length / 1024)} KB)` : `[artwork] ${kind}: skipped`);
    } catch (e) {
      out[kind] = "";
      console.warn(`[artwork] ${kind}: FAILED (${e.message}). Save the image as artwork/${kind}.png and rebuild.`);
    }
  }
  out.screenshots = await resolveScreenshots(cfg.screenshots);
  console.log(`[artwork] screenshots: ${out.screenshots.length} loaded (cap ${MAX_SCREENSHOTS})`);
  const TYPE = `{ hero: string; grid: string; logo: string; icon: string; screenshots: string[] }`;
  const body = `// AUTO-GENERATED by scripts/fetch-artwork.mjs - do not edit.\nexport const ARTWORK: ${TYPE} = ${JSON.stringify(out)};\n`;
  writeFileSync(join(root, "frontend", "artwork.generated.ts"), body);
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) await main();
