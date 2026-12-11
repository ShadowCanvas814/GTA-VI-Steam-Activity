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
local BACKEND_VERSION = "1.4.2"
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

local function on_load()
  millennium.ready()
end

local function on_unload() end

return {
  on_load = on_load,
  on_unload = on_unload,
}
