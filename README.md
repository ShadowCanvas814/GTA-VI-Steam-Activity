<h1 align="center">GTA VI Activity Tracker</h1>

<p align="center">
  A <a href="https://steambrew.app">Millennium</a> plugin that adds a live <b>Activity</b> feed to the Library page of your
  non-Steam <i>Grand Theft Auto VI</i> shortcut.
</p>

<p align="center">
  <img alt="Millennium 3.x" src="https://img.shields.io/badge/Millennium-3.x-1a9fff">
  <img alt="Platform: Windows" src="https://img.shields.io/badge/platform-Windows-lightgrey">
  <img alt="No API keys" src="https://img.shields.io/badge/API%20keys-none-brightgreen">
</p>

## Preview

**Before**: a non-Steam game with nothing but a "detailed information is unavailable" note.

![Before: the stock GTA VI Library page](images/preview-before.png)

**After**: the latest GTA VI news, in a native-looking Activity section with your own artwork.

![After: the GTA VI Library page with the Activity section](images/preview-after.png)

## Features

- **Native look.** A large "latest update" card (your hero and poster art), then a list of recent updates.
- **Tagged updates.** Each item is labelled **Trailer**, **Pre-order**, **Music**, **Release**, **Update**, **Announcement** or **News**, with a relative date.
- **No Steam App ID needed.** The page is recognised by the note Steam shows for non-Steam games. That note is collapsed so Activity takes its place.
- **Opens in your browser.** Click any item to read it.
- **No API keys, no accounts.**
- **Works offline.** The last result is cached, so the section still shows something without a connection.

**Where the news comes from:** Rockstar Newswire first. If Rockstar blocks the request, the plugin falls back to a Google News RSS search for GTA VI. A small label at the top right of the section shows which source was used.

## Quick start

```
bun install
bun run build
```

Then fully exit and restart Steam, and enable the plugin under **Millennium → Plugins**. Full steps are below.

## Requirements

- Steam with **Millennium 3.x** (built and tested against v3.7.0 on Windows)
- **[Bun](https://bun.sh)** *or* **[Node.js](https://nodejs.org)** with npm, to build the plugin
- A non-Steam shortcut named **Grand Theft Auto VI** in your Library

## Installation

1. **Fully exit Steam.** Right-click the Steam icon in the system tray and choose **Exit**. Closing the window is not enough.
2. **Remove old versions.** Delete any older `gta6-activity-tracker` folder or `.star` file from `<Steam>\plugins\` and `<Steam>\millennium\plugins\` (for example `C:\Program Files (x86)\Steam\millennium\plugins\`).
3. **Unzip this project** somewhere normal, such as your Desktop. Don't put it inside the Steam folder.
4. **Build it.** Open a terminal in the folder that contains `millennium.toml` and run one of:

   | Bun | Node.js |
   | --- | --- |
   | `bun install` | `npm install` |
   | `bun run build` | `npm run build` |

   The build embeds your artwork, packs the plugin and installs it as
   `<Steam>\millennium\plugins\com.shadowcanvas.gta6activity.star`.
   Look for a line ending in `Compiled com.shadowcanvas.gta6activity release ...`.
5. **Start Steam**, go to **Millennium → Plugins**, and switch on **GTA VI Activity Tracker**. Click **Save Changes** if it appears.
6. **Open your Grand Theft Auto VI page** in the Library. The Activity section appears where the "information is unavailable" note used to be.

> **Plugin not showing up?** Check that the `.star` file is in `<Steam>\millennium\plugins\`. If the build didn't put it there, change `output_path` in `millennium.toml` from `"auto"` to `"dist"`, rebuild, and copy the generated `.star` file into that folder yourself.

## Updating

Do this every time you rebuild: new version, new artwork, any change.

1. **Fully exit Steam** from the tray icon (Exit, not Restart or reload).
   Steam only loads the plugin's backend at startup, so a partial restart can leave the old backend running behind the new interface.
2. Run the build again (`bun run build` or `npm run build`).
3. Start Steam.

## Customising the artwork

Four images are bundled into the plugin when you build.

| File | Used for |
| --- | --- |
| `hero.png` | Background of the latest-update card |
| `grid.png` | Poster thumbnail on the latest-update card |
| `logo.png` | Reserved for the logo |
| `icon.png` | Small icon beside each update in the list |

**Option A: your own files (recommended).** Put the images in the `artwork/` folder with the names above. `.png`, `.jpg`, `.webp` and `.gif` all work, and files in `artwork/` always take priority.

**Option B: links.** Edit `artwork.config.json` and give each of `hero`, `grid`, `logo` and `icon` a [SteamGridDB](https://www.steamgriddb.com) page link (for example `https://www.steamgriddb.com/hero/93842`) or a direct image link. The build downloads the images, which needs an internet connection and can be blocked by the site. If a download fails, the build prints `FAILED` for that image and carries on, so save the image into `artwork/` yourself instead.

After changing artwork, rebuild (see [Updating](#updating)).

## Troubleshooting

<details>
<summary><b>The plugin isn't listed in Millennium</b></summary>

Confirm `com.shadowcanvas.gta6activity.star` is in `<Steam>\millennium\plugins\`, then fully exit Steam from the tray icon and start it again.
</details>

<details>
<summary><b>The Millennium settings page is black</b></summary>

Move the `.star` file out of the plugins folder and restart Steam. If Millennium works again, the plugin is the cause. Report it with the output from Millennium's **Logs** page.
</details>

<details>
<summary><b>The Activity section doesn't appear</b></summary>

The page has to show Steam's "detailed information is unavailable" note. That only happens for a **non-Steam shortcut named *Grand Theft Auto VI***. Check the shortcut's name under its Properties.
</details>

<details>
<summary><b>It says "The news backend is out of date"</b></summary>

An old backend is still running. Fully exit Steam from the tray icon, make sure only one GTA VI plugin file exists in `<Steam>\millennium\plugins\`, and start Steam again.
</details>

<details>
<summary><b>It says "No GTA VI updates right now" with a grey <code>debug:</code> line</b></summary>

That line shows what Rockstar and Google News returned. Include it if you report a problem.
</details>

<details>
<summary><b>Build errors: <code>bun: command not found: starlight</code> or <code>npx</code> can't find <code>starlight</code></b></summary>

You haven't installed the dependencies in this folder yet. Run `bun install` (or `npm install`) first, then build.
</details>

<details>
<summary><b>The artwork build prints <code>FAILED</code></b></summary>

Save that image in `artwork/` under the right name (`hero.png`, `grid.png`, `logo.png` or `icon.png`) and rebuild.
</details>

For anything else, open **Millennium → Logs** and look for lines mentioning `gta6` or `com.shadowcanvas.gta6activity`.

## Uninstalling

1. Fully exit Steam.
2. Delete `<Steam>\millennium\plugins\com.shadowcanvas.gta6activity.star`.
3. Optional: delete the cached data in `<Steam>\millennium\data\gta6-activity-tracker\`.
4. Start Steam.

## Project layout

```
millennium.toml                  plugin id, version and entry points
package.json                     build scripts
artwork.config.json              optional artwork links
artwork/                         your artwork files (override the links)
images/                          screenshots used in this README
scripts/fetch-artwork.mjs        runs before each build and embeds the artwork
backend/main.lua                 fetches and caches the news
frontend/index.tsx               builds the Activity section on the Library page
frontend/artwork.generated.ts    generated at build time, do not edit
```

## Notes

- Not affiliated with Rockstar Games, Take-Two or Valve. The artwork is whatever you supply.
- Rockstar has no public news feed, so the Newswire source is a best-effort scrape and may be blocked at times. That's why the Google News fallback exists.
- Millennium plugin formats change between versions. If a future Millennium update breaks this plugin, check its changelog and rebuild.
