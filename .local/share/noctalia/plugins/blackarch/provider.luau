--!nonstrict
-- BlackArch launcher provider. Reads the tool index blackarch-launchers caches
-- (~/.local/share/blackarch/tools.tsv: <tool>\t<groups>\t<binary> per line),
-- lists every installed BlackArch tool under the `/ba` prefix, and runs the
-- chosen one in a held kitty window. The category filter bar comes from the
-- [[launcher_provider.category]] chips in plugin.toml; a tool is tagged with the
-- first of its groups that maps to a chip.

local function cachePath()
  local data = noctalia.getenv("XDG_DATA_HOME")
  if not data or data == "" then
    data = (noctalia.getenv("HOME") or "") .. "/.local/share"
  end
  return data .. "/blackarch/tools.tsv"
end

-- The raw index lines, loaded lazily once (see onQuery). Splitting the file
-- into row strings is cheap; a line is parsed into fields only when it matches
-- and is rendered, so even the whole ~2600-line set stays within Noctalia's
-- per-callback CPU budget. The earlier design parsed (regex :match) and built a
-- row for every line inside onQuery -- that overran the budget, onQuery threw,
-- and /ba came up empty. Matching and output are both capped now.
local LINES = nil
local MAX_RESULTS = 200

-- Tabler glyph per BlackArch group, so a tool carries its category's icon
-- instead of a bare terminal. Keys are the raw group shorts (t.cat); keep in
-- lockstep with the [[launcher_provider.category]] glyphs in plugin.toml.
local CATEGORY_GLYPH = {
  ai = "brain",
  ["anti-forensic"] = "eraser",
  automation = "robot",
  automobile = "car",
  backdoor = "door",
  binary = "binary",
  bluetooth = "bluetooth",
  ["code-audit"] = "file-search",
  config = "settings",
  cracker = "key",
  crypto = "lock",
  database = "database",
  debugger = "stethoscope",
  decompiler = "file-code",
  defensive = "shield-check",
  disassembler = "puzzle",
  dos = "flame",
  drone = "drone",
  exploitation = "bomb",
  fingerprint = "fingerprint",
  firmware = "cpu",
  forensic = "fingerprint",
  fuzzer = "bug",
  gpu = "components",
  hardware = "server",
  honeypot = "fish-hook",
  ids = "shield-search",
  keylogger = "keyboard",
  malware = "virus",
  misc = "box",
  mobile = "device-mobile",
  networking = "network",
  nfc = "nfc",
  packer = "package",
  proxy = "arrows-exchange",
  radio = "radio",
  recon = "binoculars",
  reversing = "transform",
  scanner = "radar",
  sniffer = "eye",
  social = "users",
  spoof = "mask",
  stego = "photo",
  ["threat-model"] = "sitemap",
  tunnel = "route",
  unpacker = "package-import",
  voip = "phone",
  webapp = "world-www",
  windows = "brand-windows",
  wireless = "wifi",
  wordlist = "list",
}

-- Load the index into an array of raw line strings, once. gmatch over newlines
-- is one cheap pass -- no per-line field parsing or lowering here. Done lazily
-- on the first query (not at module load, where the noctalia API is not always
-- ready) and cached across queries.
local function ensureLines()
  if LINES ~= nil then
    return
  end
  LINES = {}
  local content = noctalia.readFile(cachePath())
  if not content then
    return
  end
  for line in content:gmatch("[^\n]+") do
    LINES[#LINES + 1] = line
  end
end

-- Split one "tool<TAB>groups<TAB>bin" row with plain finds (no regex: a capture
-- :match per line over the whole set is what overran the budget). cat is the
-- first group -- a chip the filter bar declares.
local function parseLine(line)
  local p1 = line:find("\t", 1, true)
  if not p1 then
    return nil
  end
  local p2 = line:find("\t", p1 + 1, true)
  if not p2 then
    return nil
  end
  local tool = line:sub(1, p1 - 1)
  local bin = line:sub(p2 + 1)
  if tool == "" or bin == "" then
    return nil
  end
  local groups = line:sub(p1 + 1, p2 - 1)
  local c = groups:find(",", 1, true)
  local cat = c and groups:sub(1, c - 1) or groups
  return tool, groups, bin, cat
end

function onQuery(query)
  ensureLines()
  local text = noctalia.string.trim(query):lower()
  if #LINES == 0 then
    launcher.setResults(query, {
      {
        id = "",
        title = "No BlackArch tools indexed",
        subtitle = "run blackarch-launchers (or install BlackArch tools), then reopen",
        glyph = "alert-triangle",
      },
    })
    return
  end

  -- Tool and group names in the cache are all lowercase, so the lowered query
  -- matches against the raw line with a plain find -- no per-line :lower(). Only
  -- a matching line is parsed into fields, and output stops at MAX_RESULTS, so
  -- the per-query work is bounded however large the index is. An empty query
  -- (just `/ba`) lists the first MAX_RESULTS; type to narrow.
  local rows = {}
  local n = 0
  for _, line in ipairs(LINES) do
    if text == "" or line:find(text, 1, true) then
      local tool, groups, bin, cat = parseLine(line)
      if tool then
        n = n + 1
        rows[n] = {
          id = bin,
          title = tool,
          subtitle = groups,
          glyph = CATEGORY_GLYPH[cat] or "terminal-2",
          category = cat,
        }
        if n >= MAX_RESULTS then
          break
        end
      end
    end
  end
  launcher.setResults(query, rows)
end

function onActivate(id)
  if id == nil or id == "" then
    return
  end
  -- Hold the window open after the tool exits so its output stays readable.
  -- argv form (no shell parsing) since the binary comes from the cache.
  noctalia.runAsync({ "kitty", "--hold", "-e", id })
end
