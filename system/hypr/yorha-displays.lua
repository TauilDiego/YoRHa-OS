-- YoRHa-Shell in Hyprland: the compositor side of the DISPLAYS tab (spec 018,
-- specs/018-monitores/contracts/lado-do-compositor.md). yorha-shell.lua loads it, at the top of the
-- person's hyprland.lua. What has to hold with the shell stopped, killed or absent lives here, inside
-- Hyprland: the 15 s trial (its clock is an hl.timer), the arrangement kept per set of screens, the
-- file rule (an edited line wins and the menu forgets that screen), and the restore at login, on every
-- reload and when a screen comes or goes. The shell only asks
-- (`hyprctl repl 'return YORHA_DISPLAYS.<fn>(…)'`) and shows.
--
-- What the probes fixed (specs/018-monitores/sondagens.md):
--   * The person's hl.monitor and hl.workspace_rule calls made while the config is read are recorded
--     (the "base" of the file rule, FR-033) and forwarded; the ones their hl.on handlers make later are
--     kept apart (late_rules) and never count (S1).
--   * In Hyprland's Lua config the last rule that matches a screen wins whole, two rules with the same
--     selector merge, and the fallback "" never overrides a specific rule (S1b, c, e). So a saved value
--     is MERGED into the person's own rule that catches the screen, as that rule is forwarded, and the
--     saved screens no rule reached are emitted by port name right after the fallback and on
--     config.reloaded: a reload with no edit changes no screen's state (S3-E, F, G: 0 transitions).
--   * The rule this side emits by name carries every field of the person's rule that holds for the
--     screen, with the menu's over them (vrr, bitdepth, cm, sdr*, icc, reserved, the mode the menu never
--     changed, …), FR-038.
--   * The only file written is the product's state, $XDG_STATE_HOME/yorha-shell/displays.lua: on Keep,
--     and when a reload or a login finds the person's rules changed (the new base, and what the edit
--     made the menu forget). Atomic (.tmp + os.rename), the previous copy in .bak. It is read in a
--     sandbox with no environment, so a planted `return os.execute(…)` does nothing (S6). Never the
--     person's config (FR-042). Nothing is written during a trial (FR-023).
--   * Facts the Lua can't see (disabled screens and mirrors are not in hl.get_monitors(), which is also
--     empty on the session's first read; config errors are invisible here: S5, S6, S11) come from a
--     helper process, `yorha displays sync`, asked with hl.exec_cmd. It writes a file this side reads
--     (S12). Never hyprctl from in here (it would block the compositor), never eval from the helper
--     (eval, repl and dispatch empty the `configerrors` the shell's file rule reads).
--   * hl.monitor at run time applies on the next turn of the loop, not inside the call: what took is
--     read back by a timer (FR-026).
--   * Limits: 250 ms per eval/repl, 50 ms per callback; a reload resets every global, timer and
--     handler, which is what ends a trial on reload (FR-024, S4d).

-- Read twice in one load of the config (two include lines): the second one does nothing.
if YORHA_DISPLAYS and YORHA_DISPLAYS.real_monitor then return end
YORHA_DISPLAYS = {}
local Y = YORHA_DISPLAYS

-- The contract's version, not the package's: the shell enables Apply only when it matches (FR-027).
-- It goes up when this API or the shape of status() changes (new fields don't count).
Y.version = "1"
local STATE_VERSION = 1          -- the state file's format (FR-037: older ones convert in memory)
local NAME = "yorha-shell"

local here = (debug and debug.getinfo(1, "S").source or ""):gsub("^@", ""):match("^(.*)/[^/]*$")
local function sh_quote(s) return "'" .. (tostring(s):gsub("'", "'\\''")) .. "'" end
local home = os.getenv("HOME") or ""
Y.state_dir = (os.getenv("XDG_STATE_HOME") or (home .. "/.local/state")) .. "/" .. NAME
Y.state_path = Y.state_dir .. "/displays.lua"
Y.sync_path = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/" .. NAME .. "/displays-sync.lua"
-- The yorha command of the version in use, found from this file's own path (".../current/system/hypr/").
-- YORHA_DISPLAYS_HELPER, a global set before the include, replaces the whole command (tests).
Y.helper = YORHA_DISPLAYS_HELPER
    or (sh_quote(here and (here .. "/../../bin/yorha") or (home .. "/.local/share/" .. NAME .. "/current/bin/yorha")) .. " displays sync")
Y.session = os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or ""

-- --- small things ---------------------------------------------------------------------------------
-- A wall clock in ms (os.clock is CPU time): /proc/uptime, 10 ms steps.
local function now_ms()
  local f = io.open("/proc/uptime", "r")
  if not f then return os.time() * 1000 end
  local up = f:read("n"); f:close()
  return math.floor((up or 0) * 1000)
end
Y.now_ms = now_ms
local function copy(t) local c = {} for k, v in pairs(t) do c[k] = v end return c end
local function list(t) return type(t) == "table" and t or {} end
local function read_file(p)
  local f = io.open(p, "r")
  if not f then return nil end
  local t = f:read("a"); f:close()
  return t
end
-- Data only: a Lua table constructor run with no environment at all.
local function sandboxed(text, name)
  local chunk, err = load(text, "=" .. name, "t", {})
  if not chunk then return nil, tostring(err) end
  local ok, val = pcall(chunk)
  if not ok then return nil, tostring(val) end
  if type(val) ~= "table" then return nil, "not a table" end
  return val
end
-- The plain values of a table (strings, numbers, booleans, nested tables of them): what a rule says.
local function plain_copy(v, depth)
  local tv = type(v)
  if tv == "string" or tv == "number" or tv == "boolean" then return v end
  if tv ~= "table" or (depth or 0) > 4 then return nil end
  local c = {}
  for k, x in pairs(v) do
    if type(k) == "string" or math.type(k) == "integer" then c[k] = plain_copy(x, (depth or 0) + 1) end
  end
  return c
end

-- The state file is Lua (`return { … }`), sorted keys, so two writes of the same thing are the same bytes.
local function ser(v, ind)
  ind = ind or ""
  local tv = type(v)
  if tv == "string" then return string.format("%q", v) end
  if tv == "number" then
    if v ~= v or v == math.huge or v == -math.huge then return "nil" end
    return math.type(v) == "integer" and string.format("%d", v) or string.format("%.10g", v)
  end
  if tv == "boolean" then return tostring(v) end
  if tv ~= "table" then return "nil" end
  local keys = {}
  for k in pairs(v) do if type(k) == "string" or math.type(k) == "integer" then keys[#keys + 1] = k end end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  local out = { "{" }
  for _, k in ipairs(keys) do
    local ks = type(k) == "string" and string.format("[%q]", k) or ("[" .. k .. "]")
    out[#out + 1] = ind .. "  " .. ks .. " = " .. ser(v[k], ind .. "  ") .. ","
  end
  out[#out + 1] = ind .. "}"
  return table.concat(out, "\n")
end
Y.ser = ser
local function same(a, b) return ser(a) == ser(b) end

-- status() answers JSON, so the shell and the tests (jq) read it as it is. A table marked by arr() is a
-- list even when empty; any other table with keys 1..n is a list too.
local ARR = {}
local function arr(t) return setmetatable(t or {}, ARR) end
local function jstr(s)
  return '"' .. s:gsub('[%c"\\]', function(c)
    local m = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }
    return m[c] or string.format("\\u%04x", c:byte())
  end) .. '"'
end
local function json(v)
  local tv = type(v)
  if tv == "string" then return jstr(v) end
  if tv == "boolean" then return tostring(v) end
  if tv == "number" then
    if v ~= v or v == math.huge or v == -math.huge then return "null" end
    return math.type(v) == "integer" and string.format("%d", v) or string.format("%.10g", v)
  end
  if tv ~= "table" then return "null" end
  local n = #v
  local is_list = getmetatable(v) == ARR
  if not is_list and n > 0 then
    is_list = true
    for k in pairs(v) do if math.type(k) ~= "integer" or k < 1 or k > n then is_list = false break end end
  end
  local out = {}
  if is_list then
    for i = 1, n do out[i] = json(v[i]) end
    return "[" .. table.concat(out, ",") .. "]"
  end
  local keys = {}
  for k in pairs(v) do keys[#keys + 1] = tostring(k) end
  table.sort(keys)
  for _, k in ipairs(keys) do
    local val = v[k]
    if val == nil then val = v[tonumber(k)] end
    out[#out + 1] = jstr(k) .. ":" .. json(val)
  end
  return "{" .. table.concat(out, ",") .. "}"
end
Y.json = json

-- --- the state file -------------------------------------------------------------------------------
-- Older formats convert here, in memory, and are written in the new one at the next write (principle III).
function Y.migrate(st)
  local v = st.version
  if v == nil then v = 1 end
  if math.type(v) ~= "integer" then return nil, "unreadable: version is not a whole number" end
  if v > STATE_VERSION then return nil, "newer: format " .. v .. " (a newer YoRHa-Shell wrote it)" end
  -- (version 1 is the first: nothing to convert yet)
  st.version = STATE_VERSION
  if type(st.sets) ~= "table" then st.sets = {} end
  return st
end
-- (state, nil) or (nil, "missing" | "unreadable: …" | "newer: …")
function Y.read_state()
  local text = read_file(Y.state_path)
  if not text then return nil, "missing" end
  local st, err = sandboxed(text, "displays")
  if not st then return nil, "unreadable: " .. err end
  return Y.migrate(st)
end
-- Atomic: the new text in .tmp, the old file copied to .bak, then .tmp renamed over it.
function Y.write_state(st)
  local tmp = Y.state_path .. ".tmp"
  local f = io.open(tmp, "w")
  if not f then
    -- The state folder is the product's (the shell and `yorha` make it); made here only if missing.
    os.execute("mkdir -p " .. sh_quote(Y.state_dir))
    f = io.open(tmp, "w")
  end
  if not f then return nil, "cannot write " .. tmp end
  local wrote, err = f:write("return ", ser(st), "\n")
  local closed, cerr = f:close()
  if not wrote or not closed then os.remove(tmp); return nil, tostring(err or cerr) end
  local old = read_file(Y.state_path)
  if old then
    local b = io.open(Y.state_path .. ".bak", "w")
    if b then b:write(old); b:close() end
  end
  local ok, rerr = os.rename(tmp, Y.state_path)
  if not ok then os.remove(tmp); return nil, tostring(rerr) end
  return true
end
-- A state that may be written: not one a newer version wrote (rollback: left alone, FR-037).
local function writable() return not (Y.state_error and Y.state_error:match("^newer")) end

-- --- screens --------------------------------------------------------------------------------------
-- A screen, as this file uses it: { id, name, description, make, model, serial, enabled, mirror (the
-- source's name, or ""), visible (in hl.get_monitors), x, y, width, height, hz, scale, transform,
-- active_ws, modes = { { w, h, hz, preferred } } }.
-- FALLBACK is the output Hyprland makes when no screen is on: never a screen of the set.
local function real_screen(name) return type(name) == "string" and name ~= "" and name ~= "FALLBACK" end
local function embedded(name) return name:match("^eDP%-") ~= nil or name:match("^LVDS%-") ~= nil or name:match("^DSI%-") ~= nil end
Y.seen = {}                     -- name → the last screen seen, for one this side turned off
local function plain(m)
  local modes = {}
  for _, md in ipairs(list(m.available_modes)) do
    modes[#modes + 1] = { w = md.width, h = md.height, hz = md.refresh_rate, preferred = md.preferred == true }
  end
  local ws
  pcall(function() ws = m.active_workspace and m.active_workspace.id end)
  return { name = m.name, description = m.description or "", serial = m.serial or "", make = "", model = "",
           x = m.x or 0, y = m.y or 0, width = m.width or 0, height = m.height or 0, hz = m.refresh_rate or 0,
           scale = m.scale or 1, transform = m.transform or 0, modes = modes, enabled = true, mirror = "",
           visible = true, active_ws = ws }
end
-- What the Lua sees by itself: the screens that are on and not mirroring.
function Y.visible()
  local out = {}
  local ok, l = pcall(hl.get_monitors)
  if not ok or type(l) ~= "table" then return out end
  for _, m in ipairs(l) do
    local ok2, p = pcall(plain, m)
    if ok2 and real_screen(p.name) then out[#out + 1] = p; Y.seen[p.name] = p end
  end
  return out
end
local function mode_list(strings)
  local out = {}
  for _, s in ipairs(list(strings)) do
    local w, h, hz = tostring(s):match("^(%d+)x(%d+)@([%d%.]+)")
    if w then out[#out + 1] = { w = tonumber(w), h = tonumber(h), hz = tonumber(hz), preferred = false } end
  end
  return out
end
-- The whole set: the visible screens, plus the connected ones the Lua can't see (off or mirroring),
-- from the helper's last facts and from what this side turned off or mirrored itself (Y.hidden). A
-- screen the facts list as on that isn't visible has left since.
Y.hidden = {}                   -- name → "off" | "mirror:<source>" (set by this side), or false (turned back on)
Y.expect = {}                   -- name → until when (ms) its monitor.added/removed is this side's doing
function Y.known()
  local out, by = Y.visible(), {}
  for _, m in ipairs(out) do by[m.name] = m end
  local facts = Y.facts and list(Y.facts.monitors) or {}
  local id_name, fact_of = {}, {}
  for _, f in ipairs(facts) do
    if type(f) == "table" and real_screen(f.name) then
      fact_of[f.name] = f
      if f.id ~= nil then id_name[tostring(f.id)] = f.name end
    end
  end
  for name, f in pairs(fact_of) do
    local m = by[name]
    if m then
      m.make, m.model = tostring(f.make or ""), tostring(f.model or "")
      if m.serial == "" then m.serial = tostring(f.serial or "") end
    end
  end
  local function add_hidden(name, f, how)
    local base = f and {
      name = name, description = tostring(f.description or ""), make = tostring(f.make or ""), model = tostring(f.model or ""),
      serial = tostring(f.serial or ""), x = f.x or 0, y = f.y or 0, width = f.width or 0, height = f.height or 0,
      hz = f.refreshRate or 0, scale = f.scale or 1, transform = f.transform or 0, modes = mode_list(f.availableModes) }
      or copy(Y.seen[name] or { name = name, description = "", make = "", model = "", serial = "", x = 0, y = 0,
                                width = 0, height = 0, hz = 0, scale = 1, transform = 0, modes = {} })
    base.visible = false
    base.enabled = how ~= "off"
    base.mirror = how:match("^mirror:(.*)$") or ""
    out[#out + 1] = base
    by[name] = base
  end
  for name, how in pairs(Y.hidden) do
    if how and not by[name] then add_hidden(name, fact_of[name], how) end
  end
  for name, f in pairs(fact_of) do
    if not by[name] and Y.hidden[name] == nil then
      local src = f.mirrorOf ~= nil and tostring(f.mirrorOf) or "none"
      if f.disabled == true then add_hidden(name, f, "off")
      elseif src ~= "none" and src ~= "" then add_hidden(name, f, "mirror:" .. (id_name[src] or src)) end
    end
  end
  -- Ids (FR-044): the description, or the port without one; two with the same description, by port.
  local count = {}
  for _, m in ipairs(out) do if m.description ~= "" then count[m.description] = (count[m.description] or 0) + 1 end end
  for _, m in ipairs(out) do
    if m.description == "" then m.id = m.name
    elseif count[m.description] > 1 then m.id = m.description .. "@" .. m.name
    else m.id = m.description end
    m.embedded = embedded(m.name)
  end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end
-- The set's key: the ids of the connected screens, sorted, joined by "|".
function Y.set_key(mons)
  local ids = {}
  for _, m in ipairs(mons or Y.known()) do ids[#ids + 1] = m.id end
  table.sort(ids)
  return table.concat(ids, "|"), ids
end
function Y.monitors() return Y.known() end

-- --- modes and sizes ------------------------------------------------------------------------------
local function parse_mode(s)
  local w, h, hz = tostring(s or ""):match("^(%d+)x(%d+)@?([%d%.]*)")
  if not w then return nil end
  return tonumber(w), tonumber(h), tonumber(hz)
end
local function mode_of(m) return string.format("%dx%d@%.3f", m.width, m.height, m.hz) end
local function preferred_of(m)
  for _, md in ipairs(m.modes) do if md.preferred then return md end end
  return m.modes[1]
end
-- The size in pixels a screen has with these fields (the mode asked, or the one it has).
local function pixels(m, f)
  local w, h = parse_mode(f.mode)
  if w then return w, h end
  if f.mode == "preferred" then local p = preferred_of(m); if p then return p.w, p.h end end
  return m.width, m.height
end
-- Logical size (FR-015): pixels ÷ scale, rounded, swapped standing up.
local function logical_of(m, f)
  f = f or {}
  local w, h = pixels(m, f)
  local s = tonumber(f.scale) or m.scale
  if not s or s <= 0 then s = 1 end
  local t = math.tointeger(f.transform) or m.transform or 0
  local lw, lh = math.floor(w / s + 0.5), math.floor(h / s + 0.5)
  if t % 2 == 1 then lw, lh = lh, lw end
  return lw, lh
end
local function position_of(m, f)
  local x, y = tostring((f or {}).position or ""):match("^(%-?%d+)x(%-?%d+)$")
  if x then return tonumber(x), tonumber(y) end
  return m.x, m.y
end
-- Does the screen list this mode? "WxH" alone takes any rate; a rate within 0.01 Hz (the list's own).
local function has_mode(m, mode)
  local w, h, hz = parse_mode(mode)
  if not w then return true end
  for _, md in ipairs(m.modes) do
    if md.w == w and md.h == h and (not hz or math.abs((md.hz or 0) - hz) < 0.01) then return true end
  end
  return false
end
-- FR-048: a saved mode the screen no longer lists → the same resolution at the highest rate up to the
-- saved one; without one, the screen's preferred mode. nil when the mode is there (or there's no list).
local function substitute_mode(m, mode)
  if #m.modes == 0 or has_mode(m, mode) then return nil end
  local w, h, hz = parse_mode(mode)
  if not w then return nil end
  local best
  for _, md in ipairs(m.modes) do
    if md.w == w and md.h == h and (not hz or (md.hz or 0) <= hz + 0.01) and (not best or md.hz > best.hz) then best = md end
  end
  if best then return string.format("%dx%d@%.3f", best.w, best.h, best.hz) end
  return "preferred"
end
-- Is the screen already like that? (Then nothing is emitted: no extra mode set.) Tolerances of FR-030:
-- 0.1 Hz, 1/240 of scale, none in position.
local function already(m, f)
  if f.disabled == true then return not m.enabled end
  if not m.enabled and f.disabled ~= false then return false end
  if type(f.mirror) == "string" and f.mirror ~= "none" then return m.enabled and m.mirror == f.mirror end
  for k, v in pairs(f) do
    if k == "disabled" then
      if not m.enabled then return false end
    elseif k == "mirror" then
      if m.mirror ~= "" then return false end
    elseif not m.enabled or m.mirror ~= "" then
      return false
    elseif k == "mode" then
      local w, h, hz = parse_mode(v)
      if v == "preferred" then
        local p = preferred_of(m)
        if not p then return false end
        w, h, hz = p.w, p.h, p.hz
      end
      if not w or w ~= m.width or h ~= m.height or (hz and math.abs(hz - m.hz) > 0.1) then return false end
    elseif k == "scale" then
      if type(v) ~= "number" or math.abs(v - m.scale) > 1 / 240 then return false end
    elseif k == "position" then
      local x, y = position_of(m, f)
      if not tostring(v):match("^%-?%d+x%-?%d+$") or x ~= m.x or y ~= m.y then return false end
    elseif k == "transform" then
      if v ~= m.transform then return false end
    end
  end
  return true
end
Y.already = already

-- --- the person's rules ---------------------------------------------------------------------------
local function matches(sel, m)
  if type(sel) ~= "string" or sel == "" then return false end
  if sel == m.name then return true end
  local d = sel:match("^desc:(.*)$")
  return d ~= nil and d ~= "" and m.description ~= "" and m.description:sub(1, #d) == d
end
local function selector(r) return type(r.output) == "string" and r.output or "" end
-- The rule of the person's that holds for a screen, as Hyprland decides (S1b, c, e): the last specific
-- rule that matches (by port or by desc: prefix), merged with the earlier ones of the same selector;
-- without one, the fallback "". (rule, "name" | "desc" | "fallback") or (nil, "none").
function Y.person_rule_for(m, rules)
  rules = rules or Y.rules
  local best, how, fb
  for _, r in ipairs(rules) do
    if selector(r) == "" then fb = r
    elseif matches(r.output, m) then best, how = r, (r.output == m.name and "name" or "desc") end
  end
  local pick = best or fb
  if not pick then return nil, "none" end
  local eff = {}
  for _, r in ipairs(rules) do
    if selector(r) == selector(pick) then for k, v in pairs(r) do eff[k] = v end end
  end
  return eff, best and how or "fallback"
end
-- The rule this side emits by port name: the fields of the person's rule (FR-038: what the menu doesn't
-- touch, and what it touches but nothing was saved for), with `fields` over them.
function Y.rule_for(m, fields)
  local r = {}
  local pr = Y.person_rule_for(m)
  if pr then for k, v in pairs(pr) do r[k] = v end end
  for k, v in pairs(fields) do r[k] = v end
  r.output = m.name
  return r
end

-- What the menu may set on a screen, checked (the state file and the shell's requests both go through).
-- Never VRR, flip or bit depth (FR-011): those only travel from the person's rule.
local FIELDS = { mode = true, scale = true, position = true, transform = true, disabled = true, mirror = true }
Y.FIELDS = FIELDS
function Y.clean(f)
  if type(f) ~= "table" then return nil, "not a table" end
  local c = {}
  for k, v in pairs(f) do
    if not FIELDS[k] then return nil, "unknown field " .. tostring(k) end
    if k == "mode" and not (type(v) == "string" and v:match("^[%w%.@]+$")) then return nil, "bad mode" end
    if k == "scale" and not ((type(v) == "number" and v > 0 and v <= 10) or v == "auto") then return nil, "bad scale" end
    if k == "position" and not (type(v) == "string" and (v:match("^%-?%d+x%-?%d+$") or v:match("^auto[%w%-]*$"))) then return nil, "bad position" end
    if k == "transform" and not (math.type(v) == "integer" and v >= 0 and v <= 7) then return nil, "bad transform" end
    if k == "disabled" and type(v) ~= "boolean" then return nil, "bad disabled" end
    if k == "mirror" and not (type(v) == "string" and v:match("^[%w_.:%-]+$")) then return nil, "bad mirror" end
    c[k] = v
  end
  return c
end

-- --- the base (FR-033 to FR-036) ---------------------------------------------------------------------
-- The base is what the file asks: the hl.monitor calls of the read, in order, with their fields; a
-- selector's rules merge in order, as Hyprland merges them (S1b). (The main screen's base, FR-056, is
-- front C's section: sets[*].main_base.)
local function merged_map(rules)
  local m = {}
  for _, r in ipairs(list(rules)) do
    local sel = selector(r)
    local e = m[sel] or {}
    for k, v in pairs(r) do e[k] = v end
    m[sel] = e
  end
  return m
end
-- selector → { the merge of its first call, of its first two, … } (as text), to tell during the read
-- whether a selector is still what the base had.
local function prefixes(rules)
  local p, cur = {}, {}
  for _, r in ipairs(list(rules)) do
    local sel = selector(r)
    cur[sel] = cur[sel] or {}
    for k, v in pairs(r) do cur[sel][k] = v end
    p[sel] = p[sel] or {}
    p[sel][#p[sel] + 1] = ser(cur[sel])
  end
  return p
end
function Y.changed_selectors(old, new)
  local a, b = merged_map(old), merged_map(new)
  local out = {}
  for sel, e in pairs(a) do if not b[sel] or not same(e, b[sel]) then out[#out + 1] = sel end end
  for sel in pairs(b) do if not a[sel] then out[#out + 1] = sel end end
  table.sort(out)
  return out
end
function Y.base_now()
  return { monitors = Y.rules }
end
-- A saved screen's port and description, from its id and the ports kept with the set.
local function id_parts(set, id)
  local port = type(set.ports) == "table" and set.ports[id] or nil
  if not port then return id, id end
  if port == id then return port, "" end
  if id:sub(-(#port + 1)) == "@" .. port then return port, id:sub(1, #id - #port - 1) end
  return port, id
end
local function own_rule(rules, m)
  for _, r in ipairs(list(rules)) do if selector(r) ~= "" and matches(r.output, m) then return true end end
  return false
end
-- FR-034: what the menu kept for the screens an edited selector catches, in every set, goes; the
-- fallback "" counts for the screens with no rule of their own. The port a screen is on never counts.
-- Returns the "<set> › <id>" forgotten, and the ids by set.
function Y.forget_selectors(st, changed, rules)
  local gone, fallback = {}, false
  for _, s in ipairs(changed) do if s == "" then fallback = true end end
  for key, set in pairs(st.sets) do
    if type(set) == "table" and type(set.screens) == "table" then
      for id in pairs(set.screens) do
        local port, desc = id_parts(set, id)
        local m = { name = port, description = desc }
        local hit = false
        for _, sel in ipairs(changed) do if sel ~= "" and matches(sel, m) then hit = true break end end
        if not hit and fallback and not own_rule(rules, m) then hit = true end
        if hit then set.screens[id] = nil; gone[#gone + 1] = key .. " › " .. id end
      end
      if next(set.screens) == nil and set.main == nil then st.sets[key] = nil end
    end
  end
  table.sort(gone)
  return gone
end

-- --- emitting -------------------------------------------------------------------------------------
local real_monitor, real_ws_rule = hl.monitor, hl.workspace_rule
Y.real_monitor, Y.real_ws_rule = real_monitor, real_ws_rule
-- Remember what this side turned off, mirrored or turned back on: those screens leave hl.get_monitors()
-- and raise monitor.removed/added, which is not a screen coming or going (FR-043).
local function track(rule, name)
  if rule.disabled == true then Y.hidden[name] = "off"
  elseif type(rule.mirror) == "string" and rule.mirror ~= "none" and rule.mirror ~= "" then Y.hidden[name] = "mirror:" .. rule.mirror
  elseif rule.disabled == false or rule.mirror == "none" then Y.hidden[name] = false end
  if rule.disabled ~= nil or rule.mirror ~= nil then Y.expect[name] = now_ms() + 3000 end
end
Y.emitted = 0                   -- rules this side sent since the load (SC-007 counts them)
Y.touched = {}                  -- port name → this side sent it a rule of its own (or merged one) this session
local function emit(rule, name)
  track(rule, name)
  Y.touched[name] = true
  Y.emitted = Y.emitted + 1
  local ok, err = pcall(real_monitor, rule)
  if not ok then Y.emit_error = { at = os.time(), output = name, error = tostring(err) } end
  return ok
end
Y.emit = emit
-- A list of { m, fields } in an order that never puts two screens over each other on the way: screens
-- turned on first, then the ones moving right (rightmost first), then the ones moving left (leftmost
-- first), the ones turned off last (FR-049 holds at every step, SC-006).
local function ordered(entries)
  local on, right, left, off = {}, {}, {}, {}
  for _, e in ipairs(entries) do
    local f = e.fields
    local x = position_of(e.m, f)
    e.tx = x
    if f.disabled == true then off[#off + 1] = e
    elseif not e.m.enabled then on[#on + 1] = e
    elseif x >= e.m.x then right[#right + 1] = e
    else left[#left + 1] = e end
  end
  table.sort(right, function(a, b) return a.tx > b.tx end)
  table.sort(left, function(a, b) return a.tx < b.tx end)
  local out = {}
  for _, l in ipairs({ on, right, left, off }) do for _, e in ipairs(l) do out[#out + 1] = e end end
  return out
end
-- Two cases wait one beat (150 ms) for the rest of the batch, because Hyprland applies the whole batch in its next
-- cycle and a mirror is not an output of its own (junção, US3.9): a screen going off while another stops mirroring
-- (else, for a moment, no output at all: the shell's windows fall on Qt's placeholder screen), and a screen
-- mirroring one that this batch turns back on (else Hyprland refuses to mirror a screen that is still off, and a
-- Revert left the mirror a normal screen).
local function emit_all(entries, skip_same)
  local n, later = 0, {}
  local unmirror, turn_on = false, {}
  for _, e in ipairs(entries) do
    local f = e.fields
    if e.m.mirror ~= "" and f.mirror == "none" then unmirror = true end
    if not e.m.enabled and f.disabled ~= true then turn_on[e.m.name] = true end
  end
  for _, e in ipairs(ordered(entries)) do
    if not (skip_same and already(e.m, e.fields)) then
      local f = e.fields
      if (unmirror and f.disabled == true)
          or (type(f.mirror) == "string" and f.mirror ~= "none" and turn_on[f.mirror]) then
        later[#later + 1] = e
      elseif emit(Y.rule_for(e.m, e.fields), e.m.name) then
        n = n + 1
      end
    end
  end
  if #later > 0 then
    hl.timer(function()
      for _, e in ipairs(later) do emit(Y.rule_for(e.m, e.fields), e.m.name) end
    end, { timeout = 150, type = "oneshot" })
    n = n + #later
  end
  return n
end
-- FR-049: would these changes leave no screen on (on and not mirroring)?
function Y.all_off(mons, changes)
  local on = 0
  for _, m in ipairs(mons) do
    local enabled, mirror = m.enabled, m.mirror ~= ""
    local c = changes[m.name]
    if c then
      if c.disabled ~= nil then enabled = not c.disabled end
      if c.mirror == "none" then mirror = false elseif type(c.mirror) == "string" then mirror = true end
    end
    if enabled and not mirror then on = on + 1 end
  end
  return #mons > 0 and on == 0
end

-- --- the wrapper (S1) and the merged restore (S3) ---------------------------------------------------
Y.load_phase = true
Y.rules, Y.ws_rules, Y.late_rules = {}, {}, {}
-- port name → { m, saved, covered, merged, suspect }: the screens of this set with something to apply,
-- at load. `suspect`: the rule that caught it differs from the base, so it went as the person wrote it
-- (the comparison after the read decides: forget, or apply the saved value then).
Y.pending = {}
Y.old_prefix = nil              -- the base's prefixes (set at load when there is a base)
local new_count, new_merged = {}, {}
local function emit_uncovered()
  for name, p in pairs(Y.pending) do
    if not p.covered then
      p.covered = true
      if not p.suspect then emit(Y.rule_for(p.m, p.saved), name); p.merged = true end
    end
  end
end
-- Is this selector still what the base had, call for call? (No base: yes; nothing is ever forgotten.)
local function still_base(sel)
  if not Y.old_prefix then return true end
  local want = Y.old_prefix[sel] and Y.old_prefix[sel][new_count[sel]]
  return want ~= nil and want == ser(new_merged[sel])
end
hl.monitor = function(t)
  if type(t) ~= "table" then return real_monitor(t) end
  if not Y.load_phase then
    if #Y.late_rules < 64 then Y.late_rules[#Y.late_rules + 1] = plain_copy(t) end
    -- A rule from one of the person's hl.on handlers (or a timer one of them set) at run time: the
    -- arrangement this side keeps prevails over it (fix of 15.11, the owner's glue in monitors.lua).
    if Y.person_depth > 0 and Y.prevail then
      local ok, handled, res = pcall(Y.prevail, t)
      if ok and handled then return res end
    end
    return real_monitor(t)
  end
  local rec = plain_copy(t)
  Y.rules[#Y.rules + 1] = rec
  local sel = selector(rec)
  new_count[sel] = (new_count[sel] or 0) + 1
  new_merged[sel] = new_merged[sel] or {}
  for k, v in pairs(rec) do new_merged[sel][k] = v end
  local ok_base = still_base(sel)
  if sel == "" then
    -- the fallback: forwarded, then the saved screens no specific rule reached, by name; if the
    -- fallback changed, the screens it alone catches go as the file says (FR-034)
    local r = real_monitor(t)
    for _, p in pairs(Y.pending) do
      if not p.covered and not own_rule(Y.rules, p.m) then p.suspect = not ok_base end
    end
    emit_uncovered()
    return r
  end
  local hit = {}
  for name, p in pairs(Y.pending) do if matches(sel, p.m) then hit[#hit + 1] = name end end
  if #hit == 1 then
    local p = Y.pending[hit[1]]
    p.covered = true
    p.suspect = not ok_base
    if p.suspect then return real_monitor(t) end
    local merged = copy(t)
    for k, v in pairs(p.saved) do merged[k] = v end
    p.merged = true
    Y.touched[hit[1]] = true
    track(merged, hit[1])
    return real_monitor(merged)
  end
  -- Two screens one desc: rule catches (twins, FR-044): each gets its own rule by name, right after.
  local r = real_monitor(t)
  for _, name in ipairs(hit) do
    local p = Y.pending[name]
    p.covered = true
    p.suspect = not ok_base
    if not p.suspect then emit(Y.rule_for(p.m, p.saved), name); p.merged = true end
  end
  return r
end
hl.workspace_rule = function(t)
  if type(t) == "table" and Y.load_phase then Y.ws_rules[#Y.ws_rules + 1] = plain_copy(t) end
  return real_ws_rule(t)
end

-- --- what a set gets (FR-045 to FR-050) --------------------------------------------------------------
-- The arrangement saved for a set, or nil.
local function saved_set(key)
  local sets = Y.state and Y.state.sets
  local s = type(sets) == "table" and sets[key] or nil
  return type(s) == "table" and s or nil
end
Y.saved_set = saved_set
local function saved_of(set, m)
  local sv = set and type(set.screens) == "table" and set.screens[m.id] or nil
  if type(sv) ~= "table" then return nil end
  local c = Y.clean(sv)
  return c and next(c) ~= nil and c or nil
end
-- FR-047: a set never seen. Each screen known from another set takes the mode, scale and rotation it
-- had in the set kept last; the others stay as the file or the compositor give them; then all glue,
-- left to right, the new ones on the right. nil when nothing is known about any of them.
local function inherited(mons, key)
  local sets = Y.state and type(Y.state.sets) == "table" and Y.state.sets or {}
  local plan, any = {}, false
  for _, m in ipairs(mons) do
    local best, at
    for k, set in pairs(sets) do
      local sv = k ~= key and saved_of(set, m) or nil
      if sv and (sv.mode or sv.scale or sv.transform ~= nil) and (not at or (tonumber(set.at) or 0) > at) then
        best, at = sv, tonumber(set.at) or 0
      end
    end
    if best then
      plan[m.name] = { mode = best.mode, scale = best.scale, transform = best.transform }
      any = true
    end
  end
  if not any then return nil end
  local row = {}
  for _, m in ipairs(mons) do if m.enabled and m.mirror == "" then row[#row + 1] = m end end
  table.sort(row, function(a, b)
    local ka, kb = plan[a.name] and 0 or 1, plan[b.name] and 0 or 1
    if ka ~= kb then return ka < kb end
    if a.x ~= b.x then return a.x < b.x end
    return a.name < b.name
  end)
  local x = 0
  for _, m in ipairs(row) do
    local f = plan[m.name] or {}
    f.position = x .. "x0"
    plan[m.name] = f
    x = x + (logical_of(m, f))
  end
  return plan
end
-- What this side applies to a set now: { [name] = fields }, how ("saved" | "inherited" | "none") and the
-- substitutes (FR-048: { [name] = { asked, using } }). (The main screen: front C's section.)
function Y.plan(mons, key)
  local by = {}
  for _, m in ipairs(mons) do by[m.name] = m end
  local set = saved_set(key)
  local plan, how = {}, "none"
  if set then
    for _, m in ipairs(mons) do
      local sv = saved_of(set, m)
      if sv then plan[m.name] = copy(sv); how = "saved" end
    end
  else
    local inh = inherited(mons, key)
    if inh then plan, how = inh, "inherited" end
  end
  local subst, moved = {}, {}
  -- FR-050: a mirror whose source isn't here (or is off, or mirrors) is a screen of its own again,
  -- on, with its own saved mode or the preferred one, glued on the right.
  local function source_ok(name)
    local s = by[name]
    if not s then return false end
    local f = plan[name] or {}
    local on = f.disabled == nil and s.enabled or f.disabled == false
    local mir = (f.mirror == nil and s.mirror ~= "") or (f.mirror ~= nil and f.mirror ~= "none")
    return on and not mir
  end
  for name, f in pairs(plan) do
    if type(f.mirror) == "string" and f.mirror ~= "none" and not source_ok(f.mirror) then
      f.mirror, f.disabled = "none", false
      f.mode = f.mode or "preferred"
      f.position = nil
      moved[#moved + 1] = name
    end
  end
  -- FR-048: a saved mode the screen no longer lists; the screens beside it keep touching (FR-015).
  local resized = {}
  for name, f in pairs(plan) do
    local m = by[name]
    local sub = f.mode and m and substitute_mode(m, f.mode)
    if sub then
      local lw0, lh0 = logical_of(m, f)
      subst[name] = { asked = f.mode, using = sub }
      f.mode = sub
      local lw1, lh1 = logical_of(m, f)
      if lw1 ~= lw0 or lh1 ~= lh0 then resized[#resized + 1] = { name = name, dw = lw1 - lw0, dh = lh1 - lh0, lw0 = lw0, lh0 = lh0 } end
    end
  end
  if #resized > 0 then
    local pos = {}
    for _, m in ipairs(mons) do
      local f = plan[m.name] or {}
      if (f.disabled == nil and m.enabled or f.disabled == false) and ((f.mirror == nil and m.mirror == "") or f.mirror == "none") then
        local x, y = position_of(m, f)
        pos[m.name] = { x = x, y = y, x0 = x, y0 = y }
      end
    end
    for _, r in ipairs(resized) do
      local p = pos[r.name]
      if p then
        for name, q in pairs(pos) do
          if name ~= r.name then
            if q.x0 >= p.x0 + r.lw0 then q.x = q.x + r.dw end
            if q.y0 >= p.y0 + r.lh0 then q.y = q.y + r.dh end
          end
        end
      end
    end
    for name, q in pairs(pos) do
      if q.x ~= q.x0 or q.y ~= q.y0 then
        plan[name] = plan[name] or {}
        plan[name].position = q.x .. "x" .. q.y
      end
    end
  end
  -- The mirrors turned back into screens go to the right of the rest.
  if #moved > 0 then
    table.sort(moved)
    local right = 0
    for _, m in ipairs(mons) do
      local f = plan[m.name] or {}
      local on = (f.disabled == nil and m.enabled) or f.disabled == false
      local own = (f.mirror == nil and m.mirror == "") or f.mirror == "none"
      local mv = false
      for _, n in ipairs(moved) do if n == m.name then mv = true end end
      if on and own and not mv then
        local x = position_of(m, f)
        right = math.max(right, x + (logical_of(m, f)))
      end
    end
    for _, name in ipairs(moved) do
      plan[name].position = right .. "x0"
      right = right + (logical_of(by[name], plan[name]))
    end
  end
  -- FR-049: never all off by the product. If the set would end with none on and this side had a hand
  -- in it (a screen it turned off, or one saved off), the built-in one, or the first, comes on at its
  -- preferred mode. All off by the person's own file alone: left alone.
  if Y.all_off(mons, plan) then
    local ours = false
    local sets = Y.state and type(Y.state.sets) == "table" and Y.state.sets or {}
    for _, m in ipairs(mons) do
      if Y.hidden[m.name] or (plan[m.name] and (plan[m.name].disabled == true or (plan[m.name].mirror or "none") ~= "none")) then ours = true end
      for _, s in pairs(sets) do
        local sv = type(s) == "table" and saved_of(s, m)
        if sv and (sv.disabled == true or (sv.mirror or "none") ~= "none") then ours = true end
      end
    end
    if ours then
      local keep = mons[1]
      for _, m in ipairs(mons) do if m.embedded then keep = m break end end
      local f = plan[keep.name] or {}
      f.disabled, f.mirror, f.mode = false, "none", f.mode or "preferred"
      plan[keep.name] = f
    end
  end
  return plan, how, subst
end

-- Apply the set's arrangement now (login, reload, a screen coming or going). Only what differs from
-- the screens' state is emitted, so a restore that finds everything in place changes nothing.
function Y.restore(why)
  local t0 = now_ms()
  local mons = Y.known()
  local key = Y.set_key(mons)
  local plan, how, subst = Y.plan(mons, key)
  local entries = {}
  for _, m in ipairs(mons) do
    if plan[m.name] then entries[#entries + 1] = { m = m, fields = plan[m.name] } end
  end
  local n = emit_all(entries, true)
  local nsub = 0
  for _ in pairs(subst) do nsub = nsub + 1 end
  Y.last_restore = { why = why, at = os.time(), rules = n, ms = now_ms() - t0, set = key, how = how,
                     substitutes = nsub }
  return n
end

-- --- the person's run-time rules (fix of 15.11; spec 018, emenda de 15.11 da FR-031) -----------------
-- The owner's monitors.lua had a "glue": hl.on handlers (hyprland.start, config.reloaded, monitor.added,
-- monitor.removed, monitor.layout_changed) that read hl.get_monitors() and called hl.monitor by port with
-- the notebook always on the left. They ran after every restore of this side and undid the kept arrangement
-- (and FR-031 said: don't fight). Now such a call, made while one of the person's handlers runs (the hl.on
-- wrapper at the end of this file), goes on with the fields this side wants for the screen over it: the
-- set's plan (what Keep saved, or the inherited one), with a running trial's fields over that. Nothing is
-- emitted on top and nothing reacts to an event, so there is no loop: the handler's own call carries the
-- kept values, and a rule that leaves a screen as it is raises no monitor.layout_changed (measured: 0.56,
-- 0.57). A run-time call is no edit of the file (FR-033); the file rule still decides at reload and login:
-- before this load's comparison, a screen whose rule changed against the saved base is left as the person's
-- call says (the file wins, FR-034). A call from anywhere else (hyprctl, a bind) is not touched: that is a
-- change from outside, and the tab warns (FR-030).
Y.person_depth = 0
Y.prevailed = { n = 0 }         -- how many of the person's run-time rules got the kept fields, and the last one
-- What this side wants each screen to be now: { [name] = fields }, and the screens.
function Y.wanted()
  local mons = Y.known()
  local key = Y.set_key(mons)
  local plan = Y.plan(mons, key)
  local tr = Y.trial
  if tr and tr.set == key then
    for name, c in pairs(tr.arrangement) do
      local f = plan[name] or {}
      for k, v in pairs(c) do f[k] = v end
      plan[name] = f
    end
  end
  return plan, mons
end
-- Before this load's comparison (Y.compare is set by after_read): did the person's file change the rule
-- that holds for this screen, against the saved base? Then the file wins and nothing is merged.
local function edited_before_compare(m)
  if Y.compare then return false end
  local st = Y.state
  if not (st and type(st.base) == "table") then return false end
  Y.early_changed = Y.early_changed or Y.changed_selectors(st.base.monitors, Y.rules)
  for _, sel in ipairs(Y.early_changed) do
    if sel == "" then
      if not own_rule(Y.rules, m) then return true end
    elseif matches(sel, m) then return true end
  end
  return false
end
-- The person's run-time rule `t`, forwarded with the kept fields: (true, what hl.monitor returned); false
-- when it isn't this side's business (the fallback "", a screen with nothing kept, a screen not here): then
-- the wrapper forwards it as it is.
function Y.prevail(t)
  local sel = selector(t)
  if sel == "" then return false end
  local plan, mons = Y.wanted()
  local hits = {}
  for _, m in ipairs(mons) do
    if matches(sel, m) and plan[m.name] and next(plan[m.name]) ~= nil and not edited_before_compare(m) then hits[#hits + 1] = m end
  end
  if #hits == 0 then return false end
  local function merged_for(m)
    local r = copy(t)
    for k, v in pairs(plan[m.name]) do r[k] = v end
    return r
  end
  local function note(m, r)
    local changed = {}
    for k, v in pairs(plan[m.name]) do if t[k] ~= v then changed[#changed + 1] = k end end
    table.sort(changed)
    Y.prevailed.n = Y.prevailed.n + 1
    Y.prevailed.last = { at = os.time(), output = sel, screen = m.name, fields = arr(changed) }
    Y.touched[m.name] = true
    track(r, m.name)
  end
  if #hits == 1 then
    local r = merged_for(hits[1])
    note(hits[1], r)
    return true, real_monitor(r)
  end
  -- Twins one desc: rule catches (FR-044): the rule as it is, then each its own by name.
  local res = real_monitor(t)
  for _, m in ipairs(hits) do
    local r = merged_for(m)
    r.output = m.name
    note(m, r)
    pcall(real_monitor, r)
  end
  return true, res
end

-- --- the trial (FR-018 to FR-026) -------------------------------------------------------------------
Y.trial = nil
-- How each screen is now, as fields a rule takes; `m` kept for a screen that goes out of view.
function Y.snapshot(mons)
  local snap = {}
  for _, m in ipairs(mons) do
    local s
    if not m.enabled then s = { disabled = true }
    elseif m.mirror ~= "" then s = { mirror = m.mirror, disabled = false }
    else s = { mode = mode_of(m), position = m.x .. "x" .. m.y, scale = m.scale, transform = m.transform, disabled = false, mirror = "none" } end
    snap[m.name] = { fields = s, m = m }
  end
  return snap
end
function Y.end_trial(why)
  local tr = Y.trial
  if not tr then return false end
  Y.trial = nil
  for _, t in ipairs({ tr.timer, tr.check }) do pcall(function() t:set_enabled(false) end) end
  Y.last_trial_end = { why = why, at = os.time() }
  return true
end
local post_revert
-- Back to the state before the Apply, for every screen the trial changed (its main screen: front C's
-- wrapper). "ok", or "error: no trial …". 1 s later the screens are read again (FR-022: what still differs is
-- reported, and FR-049 holds).
function Y.revert(why)
  local tr = Y.trial
  if not tr then return "error: no trial (reverted or none)" end
  why = why or "revert"
  Y.end_trial(why)
  local by = {}
  for _, m in ipairs(Y.known()) do by[m.name] = m end
  local entries = {}
  for name in pairs(tr.arrangement) do
    local s = tr.snapshot[name]
    local m = by[name] or (s and s.m)
    if s and m and (by[name] or Y.hidden[name]) then entries[#entries + 1] = { m = m, fields = s.fields } end
  end
  local n = emit_all(entries, false)
  Y.last_revert = { why = why, at = os.time(), rules = n, refused = tr.refused }
  hl.timer(function() post_revert(tr) end, { timeout = 1000, type = "oneshot" })
  return "ok"
end
-- FR-026: 1 s after the Apply, the screens are read again; a mode that didn't take reverts the whole
-- trial at once, and the status says which screen and which mode (lastRevert.refused).
local function check_refused(tr)
  if Y.trial ~= tr then return end
  local vis = {}
  for _, m in ipairs(Y.visible()) do vis[m.name] = m end
  for name, c in pairs(tr.arrangement) do
    local w, h, hz = parse_mode(c.mode)
    local m = vis[name]
    if w and m and c.disabled ~= true and (c.mirror == nil or c.mirror == "none")
        and (m.width ~= w or m.height ~= h or (hz and math.abs(m.hz - hz) > 0.1)) then
      tr.refused = { screen = name, id = tr.snapshot[name] and tr.snapshot[name].m.id or name, asked = c.mode, got = mode_of(m) }
      Y.revert("refused")
      return
    end
  end
  tr.checked = true
end
-- try(arrangement, ms): Apply. arrangement = { screens = { ["<port>"] = { mode, scale, position,
-- transform, disabled, mirror } }, main = "<port>" } (a plain { ["<port>"] = {…} } also works). The
-- clock is armed BEFORE the first rule (FR-018); with no Keep it reverts by itself (FR-022).
-- "ok <rules emitted>", or "error: …" with nothing changed.
function Y.try(arrangement, ms)
  ms = math.tointeger(tonumber(ms) or 15000) or 15000
  if ms < 1000 or ms > 60000 then return "error: the time is 1 to 60 s" end
  if type(arrangement) ~= "table" then return "error: no arrangement" end
  local screens, main = arrangement, nil
  if type(arrangement.screens) == "table" then screens, main = arrangement.screens, arrangement.main end
  local mons = Y.known()
  local by = {}
  for _, m in ipairs(mons) do by[m.name] = m end
  local changes, any = {}, false
  for name, f in pairs(screens) do
    if type(name) ~= "string" or not by[name] then return "error: unknown screen " .. tostring(name) end
    local c, bad = Y.clean(f)
    if not c then return "error: " .. name .. ": " .. bad end
    if type(c.mirror) == "string" and c.mirror ~= "none" then
      if not by[c.mirror] then return "error: unknown screen " .. c.mirror end
      if c.mirror == name then return "error: " .. name .. " can't mirror itself" end
    end
    changes[name] = c; any = true
  end
  if main ~= nil and not (type(main) == "string" and by[main]) then return "error: unknown main screen " .. tostring(main) end
  if not any and main == nil then return "error: nothing to apply" end
  if Y.all_off(mons, changes) then return "error: all screens would be off" end
  if Y.trial then
    Y.revert("new trial")
    mons = Y.known()
    by = {}
    for _, m in ipairs(mons) do by[m.name] = m end
  end
  local tr = { snapshot = Y.snapshot(mons), arrangement = changes, main = main, ms = ms, since = now_ms(),
               deadline = os.time() + math.ceil(ms / 1000), set = (Y.set_key(mons)), forget = false }
  tr.timer = hl.timer(function() if Y.trial == tr then Y.revert("timeout") end end, { timeout = ms, type = "oneshot" })
  Y.trial = tr
  local entries = {}
  for _, m in ipairs(mons) do
    if changes[m.name] then entries[#entries + 1] = { m = m, fields = changes[m.name] } end
  end
  local n = emit_all(entries, false)
  tr.check = hl.timer(function() check_refused(tr) end, { timeout = math.min(1000, ms - 100), type = "oneshot" })
  return "ok " .. n
end
-- Keep (FR-021): the clock is cancelled first; then the trial's fields are saved in this set only
-- (FR-045), over what was saved, in one atomic write. "ok", or "error: …" (the arrangement still holds
-- for this session; the file stays as it was).
function Y.keep()
  local tr = Y.trial
  if not tr then return "error: no trial (reverted or none)" end
  Y.end_trial("keep")
  if not writable() then return "error: not saved: " .. Y.state_error end
  local st = Y.state or { version = STATE_VERSION, sets = {} }
  st.version, st.sets = STATE_VERSION, type(st.sets) == "table" and st.sets or {}
  local mons = Y.known()
  local id_of = {}
  for _, m in ipairs(mons) do id_of[m.name] = m.id end
  if tr.forget then
    st.sets[tr.set] = nil
  else
    local set = type(st.sets[tr.set]) == "table" and st.sets[tr.set] or {}
    set.screens = type(set.screens) == "table" and set.screens or {}
    set.ports = type(set.ports) == "table" and set.ports or {}
    for name, c in pairs(tr.arrangement) do
      local id = id_of[name]
      if id then
        local cur = type(set.screens[id]) == "table" and set.screens[id] or {}
        for k, v in pairs(c) do cur[k] = v end
        set.screens[id] = cur
      end
    end
    -- the ports, so an edited rule by port finds the screens it catches in every set (FR-034)
    for _, m in ipairs(mons) do if set.screens[m.id] or set.main == m.id then set.ports[m.id] = m.name end end
    if tr.main and id_of[tr.main] then set.main = id_of[tr.main]; set.ports[set.main] = tr.main end
    set.at = os.time()
    st.sets[tr.set] = set
  end
  -- The first Keep also keeps the base of the read this session made (if that read had no error).
  if type(st.base) ~= "table" and Y.read_ok then st.base = Y.base_now() end
  local visible = {}
  for _, m in ipairs(mons) do if m.visible then visible[#visible + 1] = m end end
  st.last_set = { key = tr.set, visible = (Y.set_key(visible)) }
  Y.state = st
  local ok, err = Y.write_state(st)
  if not ok then return "error: not saved: " .. tostring(err) end
  Y.state_error = nil
  return "ok"
end
-- Forget this arrangement (FR-029): back to what the person's file says for these screens, through
-- the same trial; its Keep removes the set from the state.
function Y.forget_set(ms)
  local arrangement = {}
  for _, m in ipairs(Y.known()) do
    local f = { mode = "preferred", position = "auto", scale = 1, transform = 0, disabled = false, mirror = "none" }
    local r = Y.person_rule_for(m)
    if r then for k, v in pairs(r) do if FIELDS[k] then f[k] = v end end end
    arrangement[m.name] = f
  end
  local res = Y.try({ screens = arrangement }, ms)
  if Y.trial then Y.trial.forget = true end
  return res
end

-- --- the helper's facts (S12) --------------------------------------------------------------------
-- `yorha displays sync <token>` reads, in this order, configerrors, monitors all, workspacerules,
-- cursor:default_monitor and workspaces, and leaves $XDG_RUNTIME_DIR/yorha-shell/displays-sync.lua by
-- mv. This side looks for it every 100 ms, up to 2 s, and takes it when it carries the token it asked
-- with. One helper at a time: a request while one waits is queued, and once that one's facts are in a
-- new helper runs for every reason gathered (two at once could leave the older file last, and the
-- newer token would never come).
Y.facts = nil
Y.sync_state = { status = "none" }
local after_sync
local function poll(token, n)
  hl.timer(function()
    local w = Y.sync_wait
    if not w or w.token ~= token then return end
    local text = read_file(Y.sync_path)
    local done = text and text:find('token = "' .. token .. '"', 1, true)
    if done or n >= 20 then
      if done then Y.sync(text, token)
      else Y.sync_state = { status = "timeout", at = os.time(), why = w.why } end
      Y.sync_wait = nil
      local queued = Y.sync_queued
      Y.sync_queued = nil
      if queued then
        -- what came while this helper ran needs facts read after it: one more helper, all the reasons
        for k in pairs(w.whys) do queued[k] = true end
        Y.request_sync(nil, queued)
      else
        after_sync(w.whys)
      end
    else
      poll(token, n + 1)
    end
  end, { timeout = 100, type = "oneshot" })
end
function Y.request_sync(why, whys)
  whys = whys or {}
  if why then whys[why] = true end
  if Y.sync_wait then
    Y.sync_queued = Y.sync_queued or {}
    for k in pairs(whys) do Y.sync_queued[k] = true end
    return
  end
  Y.sync_seq = (Y.sync_seq or 0) + 1
  local token = string.format("t%d-%d", os.time(), Y.sync_seq)
  why = why or next(whys)
  Y.sync_wait = { token = token, why = why, whys = whys, t0 = now_ms() }
  local ok = pcall(hl.exec_cmd, Y.helper .. " " .. token)
  if not ok then
    Y.sync_wait = nil
    Y.sync_state = { status = "error: hl.exec_cmd failed", at = os.time(), why = why }
    after_sync(whys)
    return
  end
  poll(token, 0)
end
-- Takes the helper's file (the text, read by this side; never sent through eval). "ok" or "error: …".
function Y.sync(text, token)
  local f, err = sandboxed(text or "", "displays-sync")
  if not f then Y.sync_state = { status = "unreadable: " .. err, at = os.time() }; return "error: " .. err end
  if token and f.token ~= token then return "error: another request's facts" end
  if f.session ~= Y.session then return "error: another session's facts" end
  local w0 = Y.sync_wait and Y.sync_wait.t0
  local errors = arr()
  for _, e in ipairs(list(f.errors)) do
    if type(e) == "string" and e:match("%S") then errors[#errors + 1] = e end
  end
  f.config_errors = errors          -- FR-035: with errors the file rule compares nothing
  Y.facts = f
  Y.sync_state = { status = "ok", at = os.time(), ms = w0 and (now_ms() - w0) or nil, errors = #errors }
  return "ok"
end

-- After a reload or a login, with the helper's facts: the file rule (FR-033 to FR-036), then the set's
-- arrangement where the read didn't already put it (the set the Lua guessed at load may be wrong: the
-- helper sees the whole set). The main screen comes after, from front C's section.
local function after_read(why)
  local fresh = Y.sync_state.status == "ok" and Y.facts and Y.facts.config_errors
  local nerr = fresh and #Y.facts.config_errors or nil
  local st = Y.state
  local gone = {}
  Y.read_ok = nerr == 0
  if nerr == 0 then
    local base = Y.base_now()
    local changed = {}
    if st and type(st.base) == "table" then
      changed = Y.changed_selectors(st.base.monitors, base.monitors)
      if #changed > 0 then gone = Y.forget_selectors(st, changed, base.monitors) end
    end
    Y.compare = { at = os.time(), why = why, changed = arr(changed), forgotten = arr(gone),
                  hadBase = st ~= nil and type(st.base) == "table" }
    -- The new base goes in the state when it changed (a state only exists once the tab was used).
    if st and writable() and (#gone > 0 or not same(st.base, base)) then
      st.base = base
      local ok, err = Y.write_state(st)
      if not ok then Y.compare.writeError = tostring(err) end
    end
  else
    Y.compare = { at = os.time(), why = why, skipped = nerr and "config errors" or "no facts", errors = nerr or 0 }
  end
  -- The screens the read gave a saved value that is now forgotten go back to the person's rule.
  if #gone > 0 then
    local mons = Y.known()
    local by = {}
    for _, m in ipairs(mons) do by[m.name] = m end
    local key = Y.set_key(mons)
    for name, p in pairs(Y.pending) do
      local m = by[name]
      if m and p.merged and not (saved_set(key) and saved_of(saved_set(key), m)) then
        emit(Y.rule_for(m, {}), name)
      end
    end
  end
  Y.restore(why)
end
-- FR-022: after a revert, what still differs from before the Apply is reported (lastRevert.diff),
-- and if the screens ended all off, the built-in one, or the first, comes on.
post_revert = function(tr)
  if Y.last_revert then Y.last_revert.pending_check = tr end
  Y.request_sync("revert")
end
local function check_after_revert()
  local lr = Y.last_revert
  local tr = lr and lr.pending_check
  if not tr then return end
  lr.pending_check = nil
  local mons = Y.known()
  local diff = arr()
  for _, m in ipairs(mons) do
    local s = tr.arrangement[m.name] and tr.snapshot[m.name]
    if s and not already(m, s.fields) then diff[#diff + 1] = { screen = m.name, asked = s.fields, got = Y.snapshot({ m })[m.name].fields } end
  end
  lr.diff = diff
  if Y.all_off(mons, {}) and #mons > 0 then
    local keep = mons[1]
    for _, m in ipairs(mons) do if m.embedded then keep = m break end end
    emit(Y.rule_for(keep, { disabled = false, mirror = "none", mode = "preferred" }), keep.name)
    lr.allOffFixed = keep.name
  end
end
after_sync = function(whys)
  if whys.start then after_read("start")
  elseif whys.reload then after_read("reload")
  elseif whys.hotplug then Y.restore("hotplug") end
  if whys.revert then check_after_revert() end
end

-- --- status() (the adapter reads it; contracts/adaptador.md) ---------------------------------------
function Y.status()
  local mons = Y.known()
  local key, ids = Y.set_key(mons)
  local set = saved_set(key)
  local _, how, subst = Y.plan(mons, key)
  local screens = arr()
  for _, m in ipairs(mons) do
    local fr, rhow = Y.person_rule_for(m)
    local modes = arr()
    for _, md in ipairs(m.modes) do modes[#modes + 1] = { w = md.w, h = md.h, hz = md.hz, preferred = md.preferred } end
    local lw, lh = logical_of(m, {})
    screens[#screens + 1] = {
      id = m.id, name = m.name, description = m.description, make = m.make, model = m.model, serial = m.serial,
      embedded = m.embedded, enabled = m.enabled, mirrorOf = m.mirror, visible = m.visible,
      mode = { w = m.width, h = m.height, hz = m.hz }, modes = modes, scale = m.scale, transform = m.transform,
      x = m.x, y = m.y, lw = lw, lh = lh,
      saved = saved_of(set, m),
      fileRule = (rhow == "name" or rhow == "desc") and { output = fr.output, how = rhow, fields = fr } or nil,
      substitute = subst[m.name],
    }
  end
  local tr = Y.trial
  local stateFile = "ok"
  if Y.state_error then stateFile = Y.state_error:match("^(%a+)") or "unreadable" end
  if not Y.state and not Y.state_error then stateFile = "missing" end
  local lr = Y.last_revert and { why = Y.last_revert.why, at = Y.last_revert.at, rules = Y.last_revert.rules,
                                 refused = Y.last_revert.refused, diff = Y.last_revert.diff,
                                 allOffFixed = Y.last_revert.allOffFixed } or nil
  return json({
    available = true, version = Y.version,
    set = { key = key, ids = arr(ids) },
    setHow = how,
    screens = screens,
    main = set and type(set.main) == "string" and set.main or "",
    trial = tr and { deadline = tr.deadline, remaining_ms = math.max(0, tr.since + tr.ms - now_ms()), ms = tr.ms,
                     arrangement = tr.arrangement, main = tr.main, since = tr.since, forget = tr.forget } or nil,
    lastRestore = Y.last_restore, lastRevert = lr, lastTrialEnd = Y.last_trial_end, emitError = Y.emit_error,
    stateFile = stateFile, stateError = Y.state_error or "",
    sync = Y.sync_state, compare = Y.compare, emitted = Y.emitted,
    base = { monitors = arr(Y.rules), workspaces = arr(Y.ws_rules) }, lateRules = #Y.late_rules,
    savedBase = Y.state ~= nil and type(Y.state.base) == "table",
    loadPhase = Y.load_phase, session = Y.session,
    prevailed = { n = Y.prevailed.n, last = Y.prevailed.last },
  })
end

-- --- the main screen (front C, T031: FR-053 to FR-056) ---------------------------------------------
-- A set's main screen is where workspace 1 lives and where the pointer starts. Applying it (a try with
-- `main`, and the restore of a set with one saved) does three things: a workspace rule, so workspace 1
-- is born there later; hl.dsp.workspace.move, which takes it there now with its windows (S8x: the rule
-- alone doesn't move it); and cursor.default_monitor by hl.config, which Hyprland reads only when the
-- session starts (FR-055), so the pointer never jumps when a screen comes or goes. At login the main is
-- also focused once, which puts the pointer on it. The trial keeps how the three were, and its revert
-- puts them back. Its base (FR-056) is what the file says for them: the person's hl.workspace_rule calls
-- for workspace 1 (the wrapper's) and cursor:default_monitor read by the helper right after a reload or
-- the login, before this side sets anything. When that base changes, the file stands: every set forgets
-- its main. With config errors nothing is compared (FR-035). This section wraps try, revert, keep and
-- restore from the outside, so the trial and the sets above stay as they are.
local function ws1_monitor()
  local ok, n = pcall(function() local w = hl.get_workspace(1); return w and w.monitor and w.monitor.name end)
  return ok and type(n) == "string" and n or nil
end
Y.ws1_monitor = ws1_monitor
local function cursor_default()
  local ok, v = pcall(hl.get_config, "cursor.default_monitor")
  return ok and type(v) == "string" and v or ""
end
-- The person's rule for workspace 1 (the last one read), or nil.
local function person_ws1_rule()
  local pick
  for _, r in ipairs(Y.ws_rules) do if tostring(r.workspace) == "1" then pick = r end end
  return pick
end
-- What the file says for the main screen, as one text: compared, never applied.
function Y.main_file_base()
  local parts = {}
  for _, r in ipairs(Y.ws_rules) do
    if tostring(r.workspace) == "1" then
      local keys = {}
      for k in pairs(r) do keys[#keys + 1] = tostring(k) end
      table.sort(keys)
      local kv = {}
      for _, k in ipairs(keys) do kv[#kv + 1] = k .. "=" .. tostring(r[k]) end
      parts[#parts + 1] = "{" .. table.concat(kv, ",") .. "}"
    end
  end
  local cd = Y.facts and Y.facts.cursor_default_monitor
  local c = type(cd) == "table" and tostring(cd.str or "") or ""
  return table.concat(parts, ";") .. "|cursor=" .. c
end
local function emit_ws_rule(rule)
  local ok, err = pcall(Y.real_ws_rule, rule)
  if not ok then Y.emit_error = { at = os.time(), output = "workspace 1", error = tostring(err) } end
end
-- Workspace 1 and the pointer's start on `name`. `why` = "try", "restore", "start" or "reload".
function Y.apply_main(name, why)
  if type(name) ~= "string" or name == "" then return false end
  emit_ws_rule({ workspace = "1", monitor = name })
  pcall(hl.config, { cursor = { default_monitor = name } })
  local w = ws1_monitor()
  if w and w ~= name then
    -- moving the workspace takes the focus and the pointer with it: outside the login, both go back
    -- to where they were (FR-055: the pointer doesn't jump when a screen comes or goes)
    local okp, pos = pcall(hl.get_cursor_pos)
    local oka, act = pcall(function() local m = hl.get_active_monitor(); return m and m.name end)
    pcall(hl.dispatch, hl.dsp.workspace.move({ workspace = 1, monitor = name }))
    if why ~= "start" then
      if oka and type(act) == "string" and act ~= name then pcall(hl.dispatch, hl.dsp.focus({ monitor = act })) end
      if okp and pos then pcall(function() hl.dispatch(hl.dsp.cursor.move({ x = pos.x, y = pos.y })) end) end
    end
  end
  if why == "start" then pcall(hl.dispatch, hl.dsp.focus({ monitor = name })) end
  Y.last_main = { name = name, why = why, at = os.time(), from = w or "" }
  return true
end
-- The port of the set's saved main screen, when it is on and not mirroring; else nil.
local function saved_main_port()
  local mons = Y.known()
  local set = saved_set((Y.set_key(mons)))
  local id = set and type(set.main) == "string" and set.main or nil
  if not id then return nil end
  for _, m in ipairs(mons) do
    if m.id == id and m.enabled and m.mirror == "" then return m.name end
  end
  return nil
end
Y.saved_main_port = saved_main_port

local base_try, base_revert, base_keep, base_restore = Y.try, Y.revert, Y.keep, Y.restore
function Y.try(arrangement, ms)
  local main = type(arrangement) == "table" and type(arrangement.screens) == "table" and arrangement.main or nil
  if type(main) == "string" then
    local f = arrangement.screens[main]
    if type(f) == "table" and (f.disabled == true or (type(f.mirror) == "string" and f.mirror ~= "none")) then
      return "error: the main screen can't be off or a mirror"
    end
  end
  if Y.trial then Y.revert("new trial") end
  local before = { ws1 = ws1_monitor(), cursor = cursor_default() }
  local res = base_try(arrangement, ms)
  if type(main) == "string" and Y.trial and tostring(res):match("^ok") then
    Y.trial.main_before = before
    Y.apply_main(main, "try")
  end
  return res
end
function Y.revert(why)
  local tr = Y.trial
  local res = base_revert(why)
  local b = tr and tr.main_before
  if b and res == "ok" then
    local pr = person_ws1_rule()
    if pr then emit_ws_rule(pr) elseif b.ws1 then emit_ws_rule({ workspace = "1", monitor = b.ws1 }) end
    pcall(hl.config, { cursor = { default_monitor = b.cursor or "" } })
    if b.ws1 and ws1_monitor() and ws1_monitor() ~= b.ws1 then
      pcall(hl.dispatch, hl.dsp.workspace.move({ workspace = 1, monitor = b.ws1 }))
    end
    Y.last_main = { name = b.ws1 or "", why = "revert", at = os.time() }
  end
  return res
end
function Y.keep()
  local tr = Y.trial
  if tr and tr.main and not tr.forget then
    -- the base of the main goes in with it, in the same write
    Y.state = Y.state or { version = STATE_VERSION, sets = {} }
    Y.state.sets = type(Y.state.sets) == "table" and Y.state.sets or {}
    local set = type(Y.state.sets[tr.set]) == "table" and Y.state.sets[tr.set] or {}
    set.main_base = Y.main_file or Y.main_file_base()
    Y.state.sets[tr.set] = set
  end
  return base_keep()
end
-- Where the pointer and the focus were when a screen came or went: Hyprland itself takes workspace 1
-- (and the pointer) to a screen that comes back, by the rule this side set; the restore puts them back.
-- The first event of a burst wins (a screen leaving can raise more than one); one older than 5 s is from another
-- change whose restore didn't take it (junção: a reload's or the login's kept the pointer of minutes before, and
-- the next screen that left put the pointer back there, US6.3).
local function remember_pointer()
  if Y.hp_pointer and now_ms() - (Y.hp_pointer.at or 0) < 5000 then return end
  local okp, pos = pcall(hl.get_cursor_pos)
  local oka, act = pcall(function() local m = hl.get_active_monitor(); return m and m.name end)
  Y.hp_pointer = okp and pos and { x = pos.x, y = pos.y, monitor = oka and act or nil, at = now_ms() } or nil
end
hl.on("monitor.added", remember_pointer)
hl.on("monitor.removed", remember_pointer)
function Y.restore(why)
  local n = base_restore(why)
  -- at login and on reload the main waits for the helper's facts (its base is compared first). A
  -- screen that comes in the first seconds of the session is still the login (a cable's link, the
  -- lab's headless): the pointer goes to the main then too, never later (FR-055).
  local hp = Y.hp_pointer
  Y.hp_pointer = nil            -- every restore takes it, so none outlives its change
  if why ~= "start" and why ~= "reload" then
    local port = saved_main_port()
    local early = Y.started_at and now_ms() - Y.started_at < 10000
    if port then Y.apply_main(port, early and "start" or why) end
    local still = hp and hp.monitor and select(2, pcall(hl.get_monitor, hp.monitor))
    if hp and not early and still then
      local okp, pos = pcall(hl.get_cursor_pos)
      if okp and pos and (pos.x ~= hp.x or pos.y ~= hp.y) then
        if hp.monitor then pcall(hl.dispatch, hl.dsp.focus({ monitor = hp.monitor })) end
        pcall(function() hl.dispatch(hl.dsp.cursor.move({ x = hp.x, y = hp.y })) end)
      end
    end
  end
  return n
end
-- After a reload or the login, once the helper answered (or gave up): compare the main's base, then
-- apply the set's main. Polls the sync this file asked for (100 ms, up to 3 s).
local function after_read(why)
  local st = Y.state
  local errs = Y.facts and Y.facts.config_errors
  local clean = Y.facts ~= nil and not (type(errs) == "table" and #errs > 0)
  if clean then
    Y.main_file = Y.main_file_base()
    if st and type(st.sets) == "table" then
      local changed = false
      for _, set in pairs(st.sets) do
        if type(set) == "table" and set.main ~= nil then
          if set.main_base == nil then set.main_base = Y.main_file; changed = true
          elseif set.main_base ~= Y.main_file then
            set.main, set.main_base = nil, nil; changed = true; Y.main_forgot = { at = os.time(), why = why }
          end
        end
      end
      if changed then Y.write_state(st) end
    end
  end
  -- the file stands: workspace 1 goes where the person's rule puts it (a rule alone doesn't move it, S8)
  local pr = person_ws1_rule()
  if Y.main_forgot and Y.main_forgot.why == why and Y.main_forgot.at >= os.time() - 5 and pr and type(pr.monitor) == "string" then
    local w = ws1_monitor()
    if w and w ~= pr.monitor then pcall(hl.dispatch, hl.dsp.workspace.move({ workspace = 1, monitor = pr.monitor })) end
  end
  local port = saved_main_port()
  if port then Y.apply_main(port, why) end
end
local function after_read_later(why, n)
  hl.timer(function()
    if Y.sync_wait and n < 30 then after_read_later(why, n + 1) else after_read(why) end
  end, { timeout = 100, type = "oneshot" })
end
hl.on("config.reloaded", function() after_read_later("reload", 0) end)
hl.on("hyprland.start", function() Y.started_at = now_ms(); after_read_later("start", 0) end)

-- --- events -----------------------------------------------------------------------------------------
-- Registered here, before the person's handlers (the include is at the top), so the read ends first.
hl.on("config.reloaded", function()
  Y.load_phase = false
  emit_uncovered()
  -- At login the read saw no screen (S11): hyprland.start does the rest.
  if Y.login and not Y.started then return end
  Y.request_sync("reload")
end)
-- Login (Q3): the first read saw no screen (S11), so the set is restored here, once the helper has
-- said what the read asked and whether it had errors (the file rule first: an edit made with the
-- session off counts, FR-036).
local function started()
  if Y.started then return end
  Y.load_phase = false
  Y.started = true
  Y.request_sync("start")
end
hl.on("hyprland.start", started)
-- A screen comes or goes: the trial ends with nothing kept (FR-025); 1 s with no other screen event,
-- then the new set is confirmed by the helper and restored (FR-046). At login the screens appearing
-- are the session starting, not a change of set.
local function hotplug(kind)
  return function(m)
    if Y.login and not Y.started then return end
    local ok, name = pcall(function() return m.name end)
    name = ok and name or nil
    if not real_screen(name) then return end
    if Y.expect[name] and now_ms() <= Y.expect[name] then return end
    if kind == "removed" then
      Y.hidden[name] = nil
      -- The rules this side sent the screen stay in Hyprland's list and would be applied the moment it is
      -- plugged again, before its set is known (the old set's values beside screens still in the new
      -- one's: two screens over each other for 1 s, SC-006). The person's own rule for it, by name, goes
      -- last, so the screen comes back as the file has it until the restore.
      if Y.touched[name] then
        local m = Y.seen[name] or { name = name, description = "" }
        pcall(real_monitor, Y.rule_for(m, {}))
        Y.touched[name] = nil
      end
    end
    if Y.trial then Y.revert("monitor." .. kind) end
    if Y.debounce then pcall(function() Y.debounce:set_enabled(false) end) end
    Y.debounce = hl.timer(function() Y.debounce = nil; Y.request_sync("hotplug") end, { timeout = 1000, type = "oneshot" })
  end
end
hl.on("monitor.added", hotplug("added"))
hl.on("monitor.removed", hotplug("removed"))

-- --- at load ----------------------------------------------------------------------------------------
do
  local f = read_file(Y.sync_path)
  local facts = f and sandboxed(f, "displays-sync")
  if facts and facts.session == Y.session then Y.facts = facts end      -- from before this reload
  local st, err = Y.read_state()
  -- An unreadable file is set aside and the person's rules hold (FR-023); a newer one is left alone.
  if not st and err and err:match("^unreadable") then os.rename(Y.state_path, Y.state_path .. ".bak") end
  Y.state, Y.state_error = st, (err ~= "missing") and err or nil
  local mons = Y.known()
  Y.login = Y.facts == nil and #mons == 0
  if Y.login then
    -- hyprland.start is what ends a login; should it not come, the same 5 s later.
    hl.timer(started, { timeout = 5000, type = "oneshot" })
  end
  if st and type(st.base) == "table" then Y.old_prefix = prefixes(st.base.monitors) end
  -- The set at load: the one the helper confirmed last; without facts, the one kept last when the Lua
  -- sees the same screens it saw then (a screen this side turned off is still in the set, FR-043).
  local key = Y.set_key(mons)
  if not Y.facts and st and type(st.last_set) == "table" and #mons > 0 then
    local vis = {}
    for _, m in ipairs(mons) do if m.visible then vis[#vis + 1] = m end end
    if Y.set_key(vis) == st.last_set.visible and type(st.last_set.key) == "string" then key = st.last_set.key end
  end
  Y.load_key = key
  local plan = Y.plan(mons, key)
  for _, m in ipairs(mons) do
    if plan[m.name] then Y.pending[m.name] = { m = m, saved = plan[m.name], covered = false } end
  end
end

-- --- the lid (spec 017, front C: specs/017-tela-de-bloqueio/contracts/lado-do-compositor.md) -------
-- The owner's rule (D5): with another screen on, closing the lid turns off only the built-in screen, and
-- its workspaces go to the other one; opening brings it back with the set's arrangement and its
-- workspaces. Without another screen nothing happens here: logind's rule for the lid (suspend, on Arch)
-- holds, and the shell (Lid.qml) asks for the suspend if it doesn't come (FR-043). This lives here, inside
-- Hyprland, so it holds with the session locked and with the shell down (FR-042, FR-070).
--   * The switch is found by name: hl.get_devices() (or the helper's `hyprctl devices -j`), the first
--     switch whose name says "lid"; else "Lid Switch", the ACPI driver's name (research B8).
--   * A lid bind of the person's own (FR-048, B16): the wrapper below notes hl.bind while the config is
--     read; a `switch:` bind on the lid turns this whole part off (the person's config handles the lid),
--     and status().lid.personBind says so.
--   * The binds `switch:on:<name>` (closed) and `switch:off:<name>` (open) are registered after the read
--     (config.reloaded, hyprland.start), with locked = true, so they work under the lock screen.
--   * Turning the built-in screen off by the lid saves nothing and is no change of set (018 FR-043): it is
--     marked as this side's own, like any screen it turns off. With the lid closed and the built-in off
--     by it, the 018 FR-049 guard doesn't count it as a screen that may come on (FR-044): when the last
--     other screen leaves, nothing comes on, and logind or the shell suspends.
--   * A session that starts with the lid closed (login, reload) follows the same rule (FR-045): the
--     helper reads logind's LidClosed, and the rule is applied after its facts come in.
--   * The lid's memory (closed, the screen it turned off, the workspaces that were there, the mirrors it
--     undid) is kept in $XDG_RUNTIME_DIR/yorha-shell/lid.json, rewritten on every change: the shell reads
--     it (HyprlandBackend.lidState, with no hyprctl repl, which would empty configerrors), and this side
--     reads it back after a reload, which resets every Lua global. Never in the 018 state file.
--   * YORHA_LID_OUTPUT, a global set before the include, names the built-in screen (tests: a VM has no
--     eDP); YORHA_LID_SWITCH names the switch.
--   * logind's LidClosed is the truth (FR-089, fix of 12.11): a switch event can be lost while the seat is off
--     (the owner's nvidia-suspend switches to VT 63 around every suspend; the lid opened while there, and
--     Hyprland, given its devices back, never heard it), and the memory then said "closed" for hours with the
--     lid open. So it is checked against logind after the read (start, reload: the helper's LidClosed) and,
--     while this side thinks the lid is closed, every few seconds by `yorha displays lid` (one busctl, no
--     hyprctl): logind saying open is the lid opening (the built-in screen back on, as on the real event).
Y.lid = { closed = false, offByLid = "", personBind = false, personBinds = {}, device = "", registered = {},
          seen = false, otherOn = false, ws = {}, active = nil, unmirrored = {}, seq = 0 }
local LID = Y.lid
Y.lid_path = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/" .. NAME .. "/lid.json"

-- The person's binds, noted while the config is read (the include is at the top of their file).
local real_bind = hl.bind
local function lid_key(keys)
  local k = type(keys) == "string" and keys:lower() or ""
  if not k:match("^%s*switch:") then return false end
  return k:find("lid", 1, true) ~= nil or (LID.device ~= "" and k:find(LID.device:lower(), 1, true) ~= nil)
end
hl.bind = function(keys, ...)
  if Y.load_phase and lid_key(keys) then
    LID.personBind = true
    if #LID.personBinds < 8 then LID.personBinds[#LID.personBinds + 1] = tostring(keys) end
  end
  return real_bind(keys, ...)
end

-- The switches' names: hl.get_devices() (0.57: a list of HL.Device, each with `name` and `type`, "switch" for
-- the lid), then the helper's `hyprctl devices -j` (its `switches`), where the Lua has no hl.get_devices.
local function switch_names()
  local out = {}
  local ok, d = pcall(function() return hl.get_devices and hl.get_devices() end)
  if ok and type(d) == "table" then
    for _, x in pairs(d) do
      local okx, n, t = pcall(function() return x.name, x.type end)
      if okx and type(n) == "string" and tostring(t) == "switch" then out[#out + 1] = n end
    end
  end
  local f = Y.facts and type(Y.facts.devices) == "table" and Y.facts.devices or nil
  for _, s in ipairs(f and type(f.switches) == "table" and f.switches or {}) do
    if type(s) == "table" and type(s.name) == "string" and s.name ~= "" then out[#out + 1] = s.name end
  end
  return out
end
-- The lid switch's name, and whether the machine is known to have one.
local function lid_device()
  if type(YORHA_LID_SWITCH) == "string" and YORHA_LID_SWITCH ~= "" then return YORHA_LID_SWITCH, true end
  for _, n in ipairs(switch_names()) do
    if n:lower():find("lid", 1, true) then return n, true end
  end
  return "Lid Switch", false
end
-- The built-in screen (a VM has none: YORHA_LID_OUTPUT), among `mons` (Y.known(): the ones this side
-- turned off are there too).
local function lid_screen(mons)
  local want = type(YORHA_LID_OUTPUT) == "string" and YORHA_LID_OUTPUT ~= "" and YORHA_LID_OUTPUT or nil
  for _, m in ipairs(mons) do
    if (want and m.name == want) or (not want and m.embedded) then return m end
  end
  if LID.offByLid ~= "" then
    for _, m in ipairs(mons) do if m.name == LID.offByLid then return m end end
  end
  return nil
end
-- FR-041: a screen on besides the built-in one. A mirror of the built-in counts (it becomes a screen of its
-- own when the built-in goes off: the 018 FR-050 edge case).
local function other_on(mons, inner)
  for _, m in ipairs(mons) do
    if m.name ~= inner and m.enabled and (m.mirror == "" or m.mirror == inner) then return true end
  end
  return false
end
-- The workspaces on a screen: { ids }, and the one shown there.
local function workspaces_on(name)
  local ids, active = {}, nil
  local ok, l = pcall(function() return hl.get_workspaces and hl.get_workspaces() end)
  if not ok or type(l) ~= "table" then
    l = {}
    for i = 1, 20 do
      local okw, w = pcall(hl.get_workspace, i)
      if okw and w then l[#l + 1] = w end
    end
  end
  for _, w in ipairs(l) do
    local okw, id, mon = pcall(function() return w.id, w.monitor and w.monitor.name end)
    if okw and math.type(id) == "integer" and id > 0 and mon == name then ids[#ids + 1] = id end
  end
  table.sort(ids)
  local okm, a = pcall(function() local m = hl.get_monitor(name); return m and m.active_workspace and m.active_workspace.id end)
  if okm and math.type(a) == "integer" and a > 0 then active = a end
  return ids, active
end

-- The memory: one JSON line (the shell parses it); `memory` is what this side needs back after a reload.
function Y.lid_status()
  local mons = Y.known()
  local inner = lid_screen(mons)
  local dev, has = lid_device()
  LID.device = dev
  if inner then LID.otherOn = other_on(mons, inner.name) end
  local um = {}
  for k, v in pairs(LID.unmirrored) do um[#um + 1] = k .. ">" .. v end
  table.sort(um)
  local ws = {}
  for _, id in ipairs(LID.ws) do ws[#ws + 1] = tostring(id) end
  local reg = arr()
  for k in pairs(LID.registered) do reg[#reg + 1] = k end
  table.sort(reg)
  return {
    session = Y.session, version = Y.version, seq = LID.seq,
    hasLid = has or LID.seen, closed = LID.closed, offByLid = LID.offByLid, personBind = LID.personBind,
    personBinds = arr(LID.personBinds), device = dev, inner = inner and inner.name or "", otherOn = LID.otherOn,
    registered = reg, last = LID.last, at = os.time(), check = LID.check, reconciled = LID.reconciled,
    memory = string.format("closed=%s;off=%s;ws=%s;active=%s;mirror=%s", tostring(LID.closed), LID.offByLid,
                           table.concat(ws, ","), tostring(LID.active or ""), table.concat(um, ",")),
  }
end
local function write_lid()
  LID.seq = LID.seq + 1
  local ok, st = pcall(Y.lid_status)
  if not ok then Y.lid_error = tostring(st); return end
  local text = json(st) .. "\n"
  -- In place, in one write (the shell watches the file; a rename would drop its watch).
  local f = io.open(Y.lid_path, "w")
  if not f then
    os.execute("mkdir -p -m 700 " .. sh_quote(Y.lid_path:match("^(.*)/[^/]*$")))
    f = io.open(Y.lid_path, "w")
  end
  if not f then Y.lid_error = "cannot write " .. Y.lid_path; return end
  f:write(text)
  f:close()
end
Y.write_lid = write_lid
-- Back from the file after a reload (same session only).
local function read_lid_memory()
  local text = read_file(Y.lid_path)
  if not text or not text:find('"session":' .. jstr(Y.session), 1, true) then return end
  local mem = text:match('"memory":"([^"]*)"')
  if not mem then return end
  local fields = {}
  for k, v in mem:gmatch("(%w+)=([^;]*)") do fields[k] = v end
  LID.closed = fields.closed == "true"
  LID.offByLid = fields.off or ""
  LID.ws = {}
  for id in (fields.ws or ""):gmatch("%d+") do LID.ws[#LID.ws + 1] = tonumber(id) end
  LID.active = tonumber(fields.active or "")
  LID.unmirrored = {}
  for a, b in (fields.mirror or ""):gmatch("([^,>]+)>([^,]+)") do LID.unmirrored[a] = b end
  LID.seen = text:find('"hasLid":true', 1, true) ~= nil
end

-- Apply the rule for a closed lid now (the lid closing, the session starting closed, a screen coming or
-- going while it is closed). Only turns the built-in off; never on (FR-044).
function Y.lid_apply(why)
  if LID.personBind or not LID.closed then write_lid(); return end
  local mons = Y.known()
  local inner = lid_screen(mons)
  if not inner then write_lid(); return end
  LID.otherOn = other_on(mons, inner.name)
  if LID.otherOn and inner.enabled then
    -- An Apply waiting for Keep goes back first (the screens change under it).
    if Y.trial then Y.revert("lid") ; mons = Y.known() end
    local entries = {}
    -- Turned back on by a reload while the lid stayed closed: what was noted the first time still holds.
    local again = LID.offByLid == inner.name
    if not again then LID.unmirrored = {} end
    for _, m in ipairs(mons) do
      if m.name ~= inner.name and m.mirror == inner.name then
        entries[#entries + 1] = { m = m, fields = { mirror = "none", disabled = false } }
        LID.unmirrored[m.name] = inner.name
      end
    end
    if not again then LID.ws, LID.active = workspaces_on(inner.name) end
    entries[#entries + 1] = { m = inner, fields = { disabled = true } }
    emit_all(entries, false)
    LID.offByLid = inner.name
    LID.last = { what = "off", screen = inner.name, why = why, at = os.time() }
  elseif not LID.otherOn then
    LID.last = { what = "none", why = why, at = os.time(), reason = "no other screen" }
  end
  write_lid()
end
-- The lid opens: the built-in comes back (unless the set's arrangement keeps it off), the mirrors it undid
-- mirror again, then the set is restored and its workspaces go back to it.
function Y.lid_open(why)
  LID.closed = false
  if LID.personBind then write_lid(); return end
  local name = LID.offByLid
  LID.offByLid = ""
  if name == "" then LID.last = { what = "open", why = why, at = os.time() }; write_lid(); return end
  local mons = Y.known()
  local by = {}
  for _, m in ipairs(mons) do by[m.name] = m end
  local m = by[name]
  local set = saved_set((Y.set_key(mons)))
  local sv = set and m and saved_of(set, m)
  local ws, active = LID.ws, LID.active
  LID.ws, LID.active = {}, nil
  if m and not (sv and sv.disabled == true) then
    local entries = { { m = m, fields = { disabled = false } } }
    for mir, src in pairs(LID.unmirrored) do
      if by[mir] and src == name then entries[#entries + 1] = { m = by[mir], fields = { mirror = src } } end
    end
    emit_all(entries, false)
    hl.timer(function()
      if LID.closed then return end          -- closed again meanwhile: the last one wins
      Y.restore("lid")
      local okp, pos = pcall(hl.get_cursor_pos)
      local oka, act = pcall(function() local a = hl.get_active_monitor(); return a and a.name end)
      local order = {}
      for _, id in ipairs(ws) do if id ~= active then order[#order + 1] = id end end
      if active then order[#order + 1] = active end
      for _, id in ipairs(order) do
        local okw, w = pcall(hl.get_workspace, id)
        local on = okw and w and select(2, pcall(function() return w.monitor and w.monitor.name end)) or nil
        if okw and w and on ~= name then pcall(hl.dispatch, hl.dsp.workspace.move({ workspace = id, monitor = name })) end
      end
      -- moving a workspace takes the focus and the pointer: they go back to where they were
      if oka and type(act) == "string" and act ~= name then pcall(hl.dispatch, hl.dsp.focus({ monitor = act })) end
      if okp and pos then pcall(function() hl.dispatch(hl.dsp.cursor.move({ x = pos.x, y = pos.y })) end) end
      LID.last = { what = "on", screen = name, why = why, at = os.time(), workspaces = arr(order) }
      write_lid()
    end, { timeout = 400, type = "oneshot" })
  else
    LID.last = { what = "open", why = why, at = os.time(), kept = "off by the set's arrangement" }
  end
  LID.unmirrored = {}
  write_lid()
end
local function lid_event(closed)
  return function()
    LID.seen = true
    LID.changed_at = now_ms()
    if closed then
      LID.closed = true
      Y.lid_apply("lid")
      Y.lid_watch()
    else
      Y.lid_open("lid")
    end
  end
end
-- FR-089: while the lid is closed here, logind is asked every LID_CHECK_MS (a chain of oneshot timers, one
-- chain at a time; a reload resets the Lua and the read starts it again). The helper writes lid-logind.lua;
-- this side looks for its token every 100 ms, up to 2 s. logind saying open: the lid opened (Y.lid_open, as
-- the real event); closed or no answer: nothing changes.
local LID_CHECK_MS = 3000
Y.lid_check_path = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/" .. NAME .. "/lid-logind.lua"
do
  local cmd, n = Y.helper:gsub(" displays sync$", " displays lid")
  Y.lid_helper = YORHA_DISPLAYS_LID_HELPER or (n == 1 and cmd or nil)
end
LID.checks = 0
local function lid_check_poll(token, n)
  hl.timer(function()
    local text = read_file(Y.lid_check_path)
    if not (text and text:find('token = "' .. token .. '"', 1, true)) then
      if n < 20 then lid_check_poll(token, n + 1) else LID.check = { status = "timeout", at = os.time() } end
      return
    end
    local f = sandboxed(text, "lid-logind")
    if not f or f.session ~= Y.session then LID.check = { status = "unreadable", at = os.time() }; return end
    LID.check = { status = "ok", at = os.time(), logind = f.lid_closed }
    if f.lid_closed == false and LID.closed and not LID.personBind then
      LID.reconciled = { at = os.time(), why = "check" }
      Y.lid_open("logind")
    end
  end, { timeout = 100, type = "oneshot" })
end
function Y.lid_check()
  if not Y.lid_helper or not LID.closed or LID.personBind then return end
  LID.checks = LID.checks + 1
  local token = string.format("l%d-%d", os.time(), LID.checks)
  if pcall(hl.exec_cmd, Y.lid_helper .. " " .. token) then lid_check_poll(token, 0) end
end
LID.watch_gen = 0
function Y.lid_watch()
  LID.watch_gen = LID.watch_gen + 1
  local gen = LID.watch_gen
  local function tick()
    if gen ~= LID.watch_gen or not LID.closed or LID.personBind then return end
    Y.lid_check()
    hl.timer(tick, { timeout = LID_CHECK_MS, type = "oneshot" })
  end
  hl.timer(tick, { timeout = LID_CHECK_MS, type = "oneshot" })
end

-- After the read: the binds, unless the person's file has its own.
local function lid_register()
  local dev = lid_device()
  LID.device = dev
  if LID.personBind or LID.registered[dev] then return end
  local ok1 = pcall(real_bind, "switch:on:" .. dev, lid_event(true), { locked = true })
  local ok2 = pcall(real_bind, "switch:off:" .. dev, lid_event(false), { locked = true })
  if ok1 and ok2 then LID.registered[dev] = true else Y.lid_error = "bind failed for " .. dev end
end

-- FR-044: with the lid closed and the built-in off by it, a set's plan doesn't turn it on (the 018
-- FR-049 guard, and anything saved for it): that waits for the lid to open.
local lid_base_plan = Y.plan
function Y.plan(mons, key)
  local plan, how, subst = lid_base_plan(mons, key)
  if LID.closed and not LID.personBind and type(plan) == "table" then
    local inner = lid_screen(mons)
    if inner and not inner.enabled and plan[inner.name] then plan[inner.name] = nil end
  end
  return plan, how, subst
end
-- After every restore (login, reload, a screen coming or going), the lid's rule: the session that starts
-- closed (FR-045, from the helper's LidClosed) and a screen plugged with the lid closed.
local lid_base_restore = Y.restore
function Y.restore(why)
  local n = lid_base_restore(why)
  if why == "start" or why == "reload" then
    local f = Y.sync_state.status == "ok" and Y.facts or nil
    if f and type(f.lid_closed) == "boolean" then
      if f.lid_closed and not LID.closed then LID.closed = true; LID.seen = true end
      if not f.lid_closed and LID.closed then
        LID.reconciled = { at = os.time(), why = why }
        Y.lid_open(why)          -- opened while the config was read again, or the memory was stale (FR-089)
        return n
      end
    end
    lid_register()               -- the helper's facts may name the switch better
  end
  if why ~= "lid" then
    if LID.closed then Y.lid_apply(why) else write_lid() end
  end
  if LID.closed and (why == "start" or why == "reload") then Y.lid_watch() end
  return n
end
-- status() carries the lid too.
local lid_base_status = Y.status
function Y.status()
  local s = lid_base_status()
  local ok, st = pcall(Y.lid_status)
  if not ok or type(s) ~= "string" or s:sub(-1) ~= "}" then return s end
  return s:sub(1, -2) .. ',"lid":' .. json({ closed = st.closed, offByLid = st.offByLid, personBind = st.personBind,
    device = st.device, hasLid = st.hasLid, inner = st.inner, otherOn = st.otherOn, registered = st.registered,
    last = st.last }) .. "}"
end

hl.on("config.reloaded", function() lid_register(); write_lid() end)
hl.on("hyprland.start", function() lid_register(); write_lid() end)
-- A screen coming or going: what the shell reads changes (the other screen); the lid's rule itself runs
-- after the set's restore (Y.restore above).
hl.on("monitor.added", function() hl.timer(write_lid, { timeout = 300, type = "oneshot" }) end)
hl.on("monitor.removed", function() hl.timer(write_lid, { timeout = 300, type = "oneshot" }) end)
read_lid_memory()

-- --- the status file (fix of 15.11) ---------------------------------------------------------------------
-- The shell reads status() by `hyprctl repl`, which empties configerrors (019): fine with the tab on screen, not
-- every time something changes. So this side also writes status() to $XDG_RUNTIME_DIR/yorha-shell/displays-status.json
-- (in place, one write, like lid.json): after every restore (login, reload, a screen coming or going), Keep and
-- Revert, and 500 ms after the last monitor.layout_changed (a screen moved by anything). The shell reads it with
-- the tab closed, to tell (log) when the kept arrangement didn't hold (FR-030, emenda de 15.11).
Y.status_path = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/" .. NAME .. "/displays-status.json"
function Y.write_status()
  local ok, text = pcall(Y.status)
  if not ok then Y.status_error = tostring(text); return end
  local f = io.open(Y.status_path, "w")
  if not f then
    os.execute("mkdir -p -m 700 " .. sh_quote(Y.status_path:match("^(.*)/[^/]*$")))
    f = io.open(Y.status_path, "w")
  end
  if not f then Y.status_error = "cannot write " .. Y.status_path; return end
  f:write(text, "\n")
  f:close()
end
local function status_soon(ms)
  if Y.status_timer then pcall(function() Y.status_timer:set_enabled(false) end) end
  Y.status_timer = hl.timer(function() Y.status_timer = nil; Y.write_status() end, { timeout = ms or 300, type = "oneshot" })
end
do
  local w_restore, w_keep, w_revert = Y.restore, Y.keep, Y.revert
  function Y.restore(why) local n = w_restore(why); status_soon(); return n end
  function Y.keep() local r = w_keep(); status_soon(); return r end
  function Y.revert(why) local r = w_revert(why); status_soon(1200); return r end
end
hl.on("monitor.layout_changed", function() status_soon(500) end)

-- --- the person's handlers (fix of 15.11) -----------------------------------------------------------------
-- Last in this file, so only what the person's config registers after the include is wrapped (this side's own
-- hl.on handlers above are not): while one of the person's hl.on callbacks runs, or a timer one of them set
-- (or the config set while it was read), Y.person_depth > 0 and hl.monitor lets the kept arrangement prevail
-- (Y.prevail above). A person's bind is not wrapped: a key pressed is the person acting, and the tab warns.
do
  local real_on, real_timer = hl.on, hl.timer
  -- This file's own calls are never the person's (its config.reloaded handlers run while load_phase is still true).
  local SELF = debug and debug.getinfo(1, "S").source or nil
  local function from_self()
    local info = debug and debug.getinfo(3, "S")
    return SELF ~= nil and info ~= nil and info.source == SELF
  end
  local function as_person(fn)
    if type(fn) ~= "function" then return fn end
    return function(...)
      Y.person_depth = Y.person_depth + 1
      local r = table.pack(pcall(fn, ...))
      Y.person_depth = Y.person_depth - 1
      if not r[1] then error(r[2], 0) end
      return table.unpack(r, 2, r.n)
    end
  end
  if type(real_on) == "function" then
    hl.on = function(ev, fn, ...)
      if (Y.load_phase or Y.person_depth > 0) and not from_self() then fn = as_person(fn) end
      return real_on(ev, fn, ...)
    end
  end
  if type(real_timer) == "function" then
    hl.timer = function(fn, ...)
      if (Y.load_phase or Y.person_depth > 0) and not from_self() then fn = as_person(fn) end
      return real_timer(fn, ...)
    end
  end
end
