# GTA VI Activity Tracker

A [Millennium](https://steambrew.app) plugin that adds an **Activity** section to the Library page of a non-Steam *Grand Theft Auto VI* shortcut, with the latest GTA VI news and your own artwork.

- Looks like a native part of the page: a large "latest update" card with your hero and poster art, followed by a list of recent updates tagged **Trailer**, **Pre-order**, **Music**, **Release**, **Update**, **Announcement** or **News**.
- Works without a Steam App ID. The page is recognised by the "detailed information is unavailable" note Steam shows for non-Steam games, and that note is collapsed so Activity takes its place.
- Clicking an item opens it in your default browser.
- No API keys and no accounts.

**News sources:** Rockstar Newswire first. If Rockstar blocks the request, it falls back to a Google News RSS search for GTA VI. The small label at the top right of the section says which one was used. The last result is cached, so the section still shows something if you are offline.

## Preview

# Before:

![preview](GTA-VI-Steam-Activity/previewbefore.png)

# After:

![preview](GTA-VI-Steam-Activity/previewafter.png)

## Requirements

- Steam with **Millennium 3.x** installed (built and tested against v3.7.0, Windows).
- **[Bun](https://bun.sh)** *or* **[Node.js](https://nodejs.org)** (with npm) to build the plugin.
- A non-Steam shortcut named **Grand Theft Auto VI** in your Library.

## Install

1. **Fully exit Steam.** Right-click the Steam icon in the system tray and choose **Exit**. Closing the window is not enough.
2. **Remove old versions.** Delete any older `gta6-activity-tracker` folder or `.star` file in `<Steam>\plugins\` and `<Steam>\millennium\plugins\` (for example `C:\Program Files (x86)\Steam\millennium\plugins\`).
3. **Unzip** this project somewhere normal, such as your Desktop or Downloads. Do not put it inside the Steam folder.
4. **Open a terminal in the project folder** (the one containing `millennium.toml`) and run:

   With Bun:
   ```
   bun install
   bun run build
   ```

   With Node.js:
   ```
   npm install
   npm run build
   ```

   The build embeds your artwork, then packs the plugin and installs it as
   `<Steam>\millennium\plugins\com.shadowcanvas.gta6activity.star`.
   You should see a line ending in `Compiled com.shadowcanvas.gta6activity release ...`.
5. **Start Steam**, open **Millennium → Plugins**, and switch on **GTA VI Activity Tracker**. If a **Save Changes** button appears, click it.
6. Open your **Grand Theft Auto VI** page in the Library. The Activity section appears where the "information is unavailable" note used to be.

> If the plugin does not show up, check that the `.star` file is in `<Steam>\millennium\plugins\`. If the build did not put it there, change `output_path` in `millennium.toml` from `"auto"` to `"dist"`, rebuild, and copy the generated `.star` file into that folder yourself.

## Updating

Whenever you rebuild (new version, new artwork, any change):

1. **Fully exit Steam** from the tray icon (Exit, not Restart or reload). Steam only loads the plugin's backend at startup, so a partial restart can leave the old backend running next to the new interface.
2. Run the build again (`bun run build` or `npm run build`).
3. Start Steam.

## Changing the artwork

The four images are bundled into the plugin when you build.

**Option A: your own files (recommended).** Put images in the `artwork/` folder, named:

| File | Used for |
| --- | --- |
| `hero.png` | Background of the latest-update card |
| `grid.png` | Poster thumbnail on the latest-update card |
| `logo.png` | Reserved for the logo |
| `icon.png` | Small icon beside each update in the list |

`.png`, `.jpg`, `.webp` and `.gif` all work. Files in `artwork/` always take priority.

**Option B: links.** Edit `artwork.config.json` with a SteamGridDB page link (for example `https://www.steamgriddb.com/hero/93842`) or a direct image link for each of `hero`, `grid`, `logo` and `icon`. On build, the script downloads each image. This needs an internet connection and may be blocked by SteamGridDB. If a download fails, the build prints `FAILED` for that image and carries on. Save the image into `artwork/` yourself instead.

Then rebuild (see **Updating**).

## Troubleshooting

| Problem | Fix |
| --- | --- |
| Plugin not listed in Millennium | Confirm `com.shadowcanvas.gta6activity.star` is in `<Steam>\millennium\plugins\`, then fully exit and restart Steam. |
| Millennium page is black | Move the `.star` file out of the plugins folder, restart Steam, and report the problem with the Millennium **Logs** output. |
| `bun: command not found: starlight` | You haven't run `bun install` in this folder yet. |
| `npx` cannot find `starlight` | Run `npm install` first. |
| "The news backend is out of date" | Fully exit Steam from the tray icon and start it again. Make sure only one GTA VI plugin file exists. |
| Activity section does not appear | The page must show Steam's "detailed information is unavailable" note, which means a non-Steam shortcut named *Grand Theft Auto VI*. |
| "No GTA VI updates right now" plus a grey `debug:` line | That line says what Rockstar and Google News returned. Include it if you report the problem. |
| Artwork build shows `FAILED` | Save the image in `artwork/` under the right name and rebuild. |

For anything else, open **Millennium → Logs** and look for lines mentioning `gta6` or `com.shadowcanvas.gta6activity`.

## Uninstall

1. Fully exit Steam.
2. Delete `<Steam>\millennium\plugins\com.shadowcanvas.gta6activity.star`.
3. Optionally delete the cached data in `<Steam>\millennium\data\gta6-activity-tracker\`.
4. Start Steam.

## Project layout

```
millennium.toml            plugin id, version and entry points
package.json               build scripts
artwork.config.json        optional artwork links
artwork/                   your artwork files (override the links)
scripts/fetch-artwork.mjs  runs before each build and embeds the artwork
backend/main.lua           fetches and caches the news
frontend/index.tsx         builds the Activity section on the Library page
frontend/artwork.generated.ts   generated at build time, do not edit
```

## Notes

- The plugin is not affiliated with Rockstar Games, Take-Two or Valve. Artwork is whatever you supply.
- Rockstar has no public news feed, so the Newswire source is a best-effort scrape and may be blocked at times. That is why the Google News fallback exists.
- Millennium plugin formats change between versions. If a future Millennium update breaks this plugin, check its changelog and rebuild.
