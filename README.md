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

![Before: the stock GTA VI Library page](preview-before.png)

**After**: the latest GTA VI news, in a native-looking Activity section with your own artwork.

![After: the GTA VI Library page with the Activity section](preview-after.png)

## Features

- **Steam-style news.** A blue **Featured** card for the latest story (your hero art as the thumbnail), then an **Activity** feed grouped under date headers like `DECEMBER 6`, the same layout Steam uses on its own game pages.
- **Labelled updates.** Each item is tagged **Trailer**, **Pre-order**, **Music**, **Release**, **Update**, **Announcement** or **News**, with the publisher name and date.
- **No Steam App ID needed.** The page is recognised by the note Steam shows for non-Steam games. That note is collapsed so Activity takes its place.
- **Launcher label.** A "Playing via" chip shows which launcher your GTA VI shortcut uses (for example **LARP City** or **Vodka**). It is detected from the shortcut, and a **Launcher** button next to the PortWatch button lets you set it yourself.
- **PortWatch VI.** A button to the [PortWatch VI fork](https://shadowcanvas814.github.io/portwatch-vi/) (it falls back to [portwatch-vi.xyz](https://portwatch-vi.xyz/) if the fork is down), a pinned card with the latest post from the PortWatch team, and a **PortWatch updates** list with its newest news.
- **Opens in your browser.** Click any item to read it.
- **No API keys, no accounts.**
- **Works offline.** The last result is cached, so the section still shows something without a connection.
- **Store page tab strip.** A row of tabs like Steam draws on its own game pages - **Store Page**, **Community Hub**, **Discussions**, **Guides**, **Support** - sits above the Activity section. **Store Page** toggles a local store-style panel built entirely from artwork and text you supply (see below); the other four open whatever links you set in `plugin.config.json`, or sit greyed out if you leave them blank.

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

## Launcher label

The "Playing via" chip is worked out in this order:

1. **`launcher` in `plugin.config.json`**, if you set one (applied on the next build).
2. **The name you saved with the Launcher button**, if any.
3. **Auto-detect.** The plugin reads your GTA VI shortcut (target, start folder and launch options) from Steam's `shortcuts.vdf` and looks for known launcher names in it.

**Setting it yourself.** Click the **Launcher ⚙** button next to **PortWatch VI** at the top of the Activity section. A small box opens: type the launcher name (for example `LARP City`) and click **Save** (or press Enter). The chip updates straight away, with no rebuild. **Use auto-detect** clears your name. The name is remembered by Steam between restarts. If you set `launcher` in `plugin.config.json`, that always wins and the box says so.

**Adding launchers to auto-detect.** The rules live in `plugin.config.json`:

```json
{
  "launcher": "",
  "launchers": [
    { "name": "LARP City", "match": ["larp"] },
    { "name": "Vodka", "match": ["vodka"] }
  ]
}
```

`match` is a list of words to look for, ignoring case, anywhere in the shortcut's target, start folder or launch options. Rebuild after editing this file (see [Updating](#updating)).

## PortWatch VI

- The **PortWatch VI** button opens your fork, `https://shadowcanvas814.github.io/portwatch-vi/`. If the fork can't be reached, the plugin uses `https://portwatch-vi.xyz/` instead, and the button shows a yellow **fallback** tag.
- The **Pinned** card shows the latest post written by the PortWatch team (the site's own announcements).
- **PortWatch updates** lists the newest posts from the site's news feed, with category and date. Click one to open it. **All PortWatch news** opens the site's news page.
- The data comes from the site's public `data/tracker.json` (on the fork first, then the main site), so what you see is only as fresh as the site itself. The last good copy is cached for when both are unreachable.
- To change the addresses, edit `PW_PRIMARY` and `PW_FALLBACK` near the PortWatch section in `backend/main.lua`, and `PORTWATCH_DEFAULT` in `frontend/index.tsx`, then rebuild.
- Not affiliated with PortWatch VI. The plugin only reads the site's published data. It doesn't touch any game files.

## Customising the artwork

Four images are bundled into the plugin when you build.

| File | Used for |
| --- | --- |
| `hero.png` | Thumbnail on the Featured card, and the banner behind the Store Page panel |
| `grid.png` | Reserved for the poster |
| `logo.png` | Logo overlaid on the Store Page banner |
| `icon.png` | Small icon beside each item in the Activity feed |

**Option A: your own files (recommended).** Put the images in the `artwork/` folder with the names above. `.png`, `.jpg`, `.webp` and `.gif` all work, and files in `artwork/` always take priority.

**Option B: links.** Edit `artwork.config.json` and give each of `hero`, `grid`, `logo` and `icon` a [SteamGridDB](https://www.steamgriddb.com) page link (for example `https://www.steamgriddb.com/hero/93842`) or a direct image link. The build downloads the images, which needs an internet connection and can be blocked by the site. If a download fails, the build prints `FAILED` for that image and carries on, so save the image into `artwork/` yourself instead.

After changing artwork, rebuild (see [Updating](#updating)).

### Store Page screenshots

The **Store Page** tab (see [Store page tab strip](#store-page-tab-strip) above) can show a horizontal strip of up to 8 screenshots, built the same way as the other artwork:

- **Your own files (recommended).** Save them as `artwork/screenshot1.png`, `artwork/screenshot2.png`, and so on, in the order you want them to appear. `.png`, `.jpg`, `.webp` and `.gif` all work. This is the only reliable way to use real screenshots from somewhere like a platform's store page for GTA VI: open the page in your own browser, save the images you want (e.g. right‑click -> Save Image As), and drop them in here. The plugin never fetches store screenshots itself.
- **Links.** Add direct image links or SteamGridDB page links to the `screenshots` array in `artwork.config.json`. These fill in after any numbered local files, up to 8 total.

Click a screenshot in the panel to open it full-size in a new tab.

### Store page text

Edit the `store` object in `plugin.config.json` to fill in the panel's description and details:

```json
{
  "store": {
    "description": "Write your own blurb here.",
    "developer": "Rockstar North",
    "publisher": "Rockstar Games",
    "releaseDate": "",
    "genre": "Action-Adventure",
    "tags": ["Open World", "Crime", "Multiplayer"]
  }
}
```

Every field is optional and starts blank; leave a field out and that row is simply not shown. Rebuild after editing (see [Updating](#updating)).

### Store page tab strip

`storeLinks` in `plugin.config.json` controls where the **Community Hub**, **Discussions**, **Guides** and **Support** tabs go:

```json
{
  "storeLinks": {
    "communityHub": "https://www.reddit.com/r/GrandTheftAutoVI_/",
    "discussions": "https://www.reddit.com/r/GTA6/",
    "guides": "",
    "support": "https://support.rockstargames.com/"
  }
}
```

A tab with a link opens it in your browser when clicked; a tab left blank (`""`, the default) is shown greyed out, with a tooltip explaining why. **Store Page** is always clickable - it opens the local panel above, not a link. Rebuild after editing (see [Updating](#updating)).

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
<summary><b>It says "Launcher: not set"</b></summary>

The strip says **Launcher: not set** when nothing was detected. Click the **Launcher ⚙** button and type the name. To make auto-detect work instead, add a rule for your launcher in `plugin.config.json` and rebuild. If the reason is `gta6_shortcut_not_found`, check that the shortcut's name contains "Grand Theft Auto VI" or "GTA 6".
</details>

<details>
<summary><b>The Activity section doesn't appear</b></summary>

The page has to show Steam's "detailed information is unavailable" note. That only happens for a **non-Steam shortcut named *Grand Theft Auto VI***. Check the shortcut's name in its Properties.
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
plugin.config.json               launcher names, launcher override, store page text and tab links
artwork/                         your artwork files, including screenshot1.png.. for the Store Page
preview-before.png / preview-after.png  screenshots used in this README
scripts/fetch-artwork.mjs        runs before each build and embeds the artwork
scripts/generate-config.mjs      runs before each build and embeds plugin.config.json
backend/main.lua                 fetches and caches the news and PortWatch posts, reads the launcher
frontend/index.tsx               builds the Activity section on the Library page
frontend/artwork.generated.ts    generated at build time, do not edit
frontend/config.generated.ts     generated at build time, do not edit
```

## Notes

- Not affiliated with Rockstar Games, Take-Two or Valve. The artwork, screenshots and store text are whatever you supply - the plugin never scrapes or embeds anyone else's store pages, and you're responsible for how you use any images or text you add.
- Rockstar has no public news feed, so the Newswire source is a best-effort scrape and may be blocked at times. That's why the Google News fallback exists.
- Millennium plugin formats change between versions. If a future Millennium update breaks this plugin, check its changelog and rebuild.
