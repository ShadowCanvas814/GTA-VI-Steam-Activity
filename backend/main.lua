-- GTA VI Activity Tracker - Millennium (Starlight) Lua backend.
-- Only one frontend-callable function now: get_news().
-- Sources, in order:
--   1. Rockstar Newswire (GTA VI tag page) - may be blocked by Rockstar's bot protection
--   2. Google News RSS for "Grand Theft Auto VI" Rockstar - free, no key
-- Results are cached so the panel still shows something if a request fails.

local millennium = require("millennium")
local http = require("http")
local json = require("json")
local fs = require("fs")

local PLUGIN_ID = "gta6-activity-tracker"
local BACKEND_VERSION = "1.7.0"
local ROCKSTAR_URL = "https://www.rockstargames.com/newswire?tag_id=431"
local GNEWS_URL = "https://news.google.com/rss/search?q=%22Grand+Theft+Auto+VI%22+Rockstar&hl=en-GB&gl=GB&ceid=GB:en"
local UA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36"

local DATA_DIR = fs.join(millennium.steam_path(), "millennium", "data", PLUGIN_ID)
local CACHE_PATH = fs.join(DATA_DIR, "news-cache.json")

local function load_cache()
  local f = io.open(CACHE_PATH, "r")
  if not f then return nil end
  local raw = f:read("*a")
  f:close()
  local ok, data = pcall(json.decode, raw)
  if ok and type(data) == "table" then return data end
  return nil
end

local function save_cache(data)
  fs.create_directories(DATA_DIR)
  local f = io.open(CACHE_PATH, "w")
  if not f then return end
  f:write(json.encode(data))
  f:close()
end

local function decode_entities(s)
  s = s:gsub("<!%[CDATA%[(.-)%]%]>", "%1")
  s = s:gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&quot;", '"'):gsub("&#39;", "'"):gsub("&apos;", "'")
  s = s:gsub("&#(%d+);", function(n) local c = tonumber(n); if c and c < 128 then return string.char(c) end return "" end)
  s = s:gsub("&amp;", "&")
  return s
end

local function clean_text(s)
  s = s:gsub("<[^>]+>", " ")
  s = decode_entities(s)
  s = s:gsub("%s+", " ")
  return (s:match("^%s*(.-)%s*$"))
end

local function has_gta6(t)
  t = t:lower()
  return t:find("grand theft auto vi", 1, true) or t:find("gta vi", 1, true) or t:find("gta 6", 1, true)
      or t:find("vice city", 1, true) or t:find("leonida", 1, true) or t:find("lucia", 1, true)
end

local diag = {}

local function from_rockstar()
  local res, err = http.get(ROCKSTAR_URL, {
    headers = { ["Accept"] = "text/html,application/xhtml+xml", ["Accept-Language"] = "en-US,en;q=0.9" },
    user_agent = UA, timeout = 12,
  })
  if not res then diag.rockstar = "request failed: " .. tostring(err); return nil end
  if res.status ~= 200 then diag.rockstar = "HTTP " .. tostring(res.status); return nil end
  local n_links = select(2, res.body:gsub("/newswire/article/", ""))
  diag.rockstar = "HTTP 200, " .. #res.body .. " bytes, " .. n_links .. " article links"

  local seen, articles = {}, {}
  for href, inner in res.body:gmatch('href="(/newswire/article/[^"]+)"[^>]*>(.-)</a>') do
    local text = clean_text(inner)
    if text ~= "" and not seen[href] then
      -- the card often starts with the genre label; drop it if there's a real title after it
      local stripped = text:gsub("^Grand Theft Auto VI%s+", "")
      if #stripped > 12 then text = stripped end
      local low = text:lower()
      local other_game = low:find("red dead", 1, true) or low:find("gta online", 1, true)
      if not other_game or has_gta6(text) then
        seen[href] = true
        articles[#articles + 1] = { title = text, url = "https://www.rockstargames.com" .. href }
        if #articles >= 12 then break end
      end
    end
  end
  if #articles == 0 then return nil end
  return articles
end

local function from_google_news()
  local res, err = http.get(GNEWS_URL, { user_agent = UA, timeout = 12 })
  if not res then diag.gnews = "request failed: " .. tostring(err); return nil end
  if res.status ~= 200 then diag.gnews = "HTTP " .. tostring(res.status); return nil end
  diag.gnews = "HTTP 200, " .. #res.body .. " bytes"
  local articles = {}
  for item in res.body:gmatch("<item>(.-)</item>") do
    local title = item:match("<title>(.-)</title>")
    local link = item:match("<link>(.-)</link>")
    local date = item:match("<pubDate>(.-)</pubDate>")
    if title and link then
      articles[#articles + 1] = { title = clean_text(title), url = decode_entities(link):match("^%s*(.-)%s*$"), date = date }
      if #articles >= 10 then break end
    end
  end
  if #articles == 0 then return nil end
  return articles
end

---@ffi
---@return string
function get_news()
  diag = {}
  local ok, rockstar = pcall(from_rockstar)
  if not ok then diag.rockstar = "lua error: " .. tostring(rockstar); rockstar = nil end
  if ok and rockstar then
    local result = { source = "Rockstar Newswire", articles = rockstar, fetchedAt = os.time(), diag = diag, v = BACKEND_VERSION }
    save_cache(result)
    return json.encode(result)
  end

  local ok2, gnews = pcall(from_google_news)
  if not ok2 then diag.gnews = "lua error: " .. tostring(gnews); gnews = nil end
  if ok2 and gnews then
    local result = { source = "Google News (Rockstar's own site blocked the request)", articles = gnews, fetchedAt = os.time(), diag = diag, v = BACKEND_VERSION }
    save_cache(result)
    return json.encode(result)
  end

  local cached = load_cache()
  if cached then
    cached.stale = true
    cached.diag = diag
    cached.v = BACKEND_VERSION
    return json.encode(cached)
  end
  return json.encode({ error = "no_news_source_reachable", articles = {}, diag = diag, v = BACKEND_VERSION })
end


-- ---------------------------------------------------------------------------
-- PortWatch VI: team announcements. Tries the main site first, then the fork.
-- ---------------------------------------------------------------------------
local PW_PRIMARY = "https://shadowcanvas814.github.io/portwatch-vi/"  -- tried first
local PW_FALLBACK = "https://portwatch-vi.xyz/"  -- used if the first one is down
local PW_CACHE_PATH = fs.join(DATA_DIR, "portwatch-cache.json")

local function read_file(path, mode)
  local f = io.open(path, mode or "r")
  if not f then return nil end
  local d = f:read("*a")
  f:close()
  return d
end

local function read_json(path)
  local raw = read_file(path)
  if not raw then return nil end
  local ok, data = pcall(json.decode, raw)
  if ok and type(data) == "table" then return data end
  return nil
end

local function write_json(path, data)
  pcall(function()
    fs.create_directories(DATA_DIR)
    local f = io.open(path, "w")
    if not f then return end
    f:write(json.encode(data))
    f:close()
  end)
end

local function pw_fetch(base)
  local res, err = http.get(base .. "data/tracker.json", { user_agent = UA, timeout = 10 })
  if not res then return nil, "request failed: " .. tostring(err) end
  if res.status ~= 200 then return nil, "HTTP " .. tostring(res.status) end
  local ok, data = pcall(json.decode, res.body)
  if not ok or type(data) ~= "table" or type(data.news) ~= "table" then return nil, "unexpected data" end
  return data
end

local function str_or(v, default)
  if type(v) == "string" then return v end
  return default
end

-- Every post from PortWatch's news feed. team = true for the ones written by the PortWatch team itself.
local function pw_posts(data, base)
  local posts = {}
  for _, n in ipairs(data.news) do
    if type(n) == "table" and type(n.id) == "string" and type(n.title) == "string" then
      posts[#posts + 1] = {
        id = n.id,
        title = n.title,
        dek = str_or(n.dek, ""),
        category = str_or(n.category, "News"),
        date = str_or(n.date, nil),
        publishedAt = str_or(n.publishedAt, nil),
        team = (n.by == "announcement"),
        url = base .. "news/" .. n.id .. ".html",
      }
      if #posts >= 12 then break end
    end
  end
  return posts
end

---@ffi
---@return string
function get_portwatch()
  local pw_diag = {}
  for _, base in ipairs({ PW_PRIMARY, PW_FALLBACK }) do
    local ok, data, err = pcall(pw_fetch, base)
    if ok and data then
      local result = {
        site = base,
        fallback = (base == PW_FALLBACK),
        posts = pw_posts(data, base),
        v = BACKEND_VERSION,
        diag = pw_diag,
      }
      write_json(PW_CACHE_PATH, result)
      return json.encode(result)
    end
    pw_diag[#pw_diag + 1] = base .. " -> " .. tostring(ok and err or data)
  end
  -- both unreachable: serve the last good copy, and point the link at the first site
  local cached = read_json(PW_CACHE_PATH) or { posts = {} }
  cached.site = PW_PRIMARY
  cached.fallback = false
  cached.down = true
  cached.stale = true
  cached.v = BACKEND_VERSION
  cached.diag = pw_diag
  return json.encode(cached)
end

-- ---------------------------------------------------------------------------
-- Which launcher is the GTA VI shortcut using? Read from Steam's shortcuts.vdf.
-- Returns the shortcut's exe / start folder / launch options; the frontend
-- matches them against the names in plugin.config.json.
-- ---------------------------------------------------------------------------
local function to_account_id(id64)
  if #id64 ~= 17 then return nil end
  local hi, lo = tonumber(id64:sub(1, 9)), tonumber(id64:sub(10))
  if not hi or not lo then return nil end
  hi = hi - 765611979
  lo = lo - 60265728
  if lo < 0 then lo = lo + 100000000; hi = hi - 1 end
  return string.format("%.0f", hi * 100000000 + lo)
end

local function account_ids()
  local ids = {}
  local raw = read_file(fs.join(millennium.steam_path(), "config", "loginusers.vdf"))
  if not raw then return ids end
  for id, block in raw:gmatch('"(7656%d+)"%s*(%b{})') do
    local acc = to_account_id(id)
    if acc then
      if block:find('"MostRecent"%s*"1"') then table.insert(ids, 1, acc) else ids[#ids + 1] = acc end
    end
  end
  return ids
end

local function vdf_field(seg, keys)
  for _, key in ipairs(keys) do
    local pat = "\1" .. key .. "\0"
    local s, e = seg:find(pat, 1, true)
    if s then
      local z = seg:find("\0", e + 1, true)
      return seg:sub(e + 1, (z or (#seg + 1)) - 1)
    end
  end
  return ""
end

local function is_gta6(name)
  local n = name:lower()
  return n:find("grand theft auto vi", 1, true) or n:find("grand theft auto 6", 1, true)
      or n:find("gta vi", 1, true) or n:find("gta 6", 1, true) or n:find("gta6", 1, true)
end

local function find_gta6_shortcut(raw)
  local marker = "\1AppName\0"
  if not raw:find(marker, 1, true) then marker = "\1appname\0" end
  local ends, pos = {}, 1
  while true do
    local s, e = raw:find(marker, pos, true)
    if not s then break end
    ends[#ends + 1] = e
    pos = e + 1
  end
  for i, e in ipairs(ends) do
    local stop = ends[i + 1] and (ends[i + 1] - #marker) or #raw
    local seg = raw:sub(e + 1, stop)
    local z = seg:find("\0", 1, true)
    local name = seg:sub(1, (z or (#seg + 1)) - 1)
    if is_gta6(name) then
      return {
        name = name,
        exe = vdf_field(seg, { "Exe", "exe" }),
        startDir = vdf_field(seg, { "StartDir" }),
        args = vdf_field(seg, { "LaunchOptions" }),
        shortcutPath = vdf_field(seg, { "ShortcutPath" }),
      }
    end
  end
  return nil
end

---@ffi
---@return string
function get_launcher()
  local ok, res = pcall(function()
    local ids = account_ids()
    if #ids == 0 then return { error = "no_steam_accounts" } end
    for _, acc in ipairs(ids) do
      local raw = read_file(fs.join(millennium.steam_path(), "userdata", acc, "config", "shortcuts.vdf"), "rb")
      if raw then
        local found = find_gta6_shortcut(raw)
        if found then found.found = true; return found end
      end
    end
    return { error = "gta6_shortcut_not_found" }
  end)
  if not ok then res = { error = "lua error: " .. tostring(res) } end
  res.v = BACKEND_VERSION
  return json.encode(res)
end

local function on_load()
  millennium.ready()
end

local function on_unload() end

return {
  on_load = on_load,
  on_unload = on_unload,
}
