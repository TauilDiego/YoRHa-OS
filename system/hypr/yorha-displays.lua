-- YoRHa-Shell in Hyprland: the compositor side of the DISPLAYS tab (spec 018,
-- specs/018-monitores/contracts/lado-do-compositor.md). yorha-shell.lua loads it, at the top of the
-- person's hyprland.lua. What has to hold with the shell stopped, killed or absent lives here, inside
-- Hyprland: the 15 s trial (its clock is an hl.timer), the arrangement kept per set of screens, and
-- its restore at login, on every reload and when a screen comes or goes. The shell only asks
-- (`hyprctl repl 'return YORHA_DISPLAYS.<fn>(…)'`) and shows.
--
-- What the probes fixed (specs/018-monitores/sondagens.md):
--   * The person's hl.monitor and hl.workspace_rule calls made while the config is read are recorded
--     (the "base" of the file rule, FR-033) and forwarded unchanged; the ones their hl.on handlers
--     make later are kept apart (late_rules) and never count (S1).
--   * In Hyprland's Lua config the last rule that matches a screen wins whole, two rules with the same
--     selector merge, and the fallback "" never overrides a specific rule (S1b, c, e). So a saved value
--     is MERGED into the person's own rule that catches the screen, as that rule is forwarded, and the
--     saved screens no rule reached are emitted by port name right after the fallback and on
--     config.reloaded: a reload with no edit changes no screen's state (S3-E, F, G: 0 transitions).
--   * The rule this side emits by name carries the fields of the person's rule it doesn't set itself
--     (vrr, bitdepth, cm, sdr*, icc, reserved, the mode the menu never changed, …), FR-038.
--   * The only file written is the product's state, $XDG_STATE_HOME/yorha-shell/displays.lua, and
--     only on Keep: atomic (.tmp + os.rename), with the previous copy in .bak. It is read in a sandbox
--     with no environment, so a planted `return os.execute(…)` does nothing (S6). Never the person's
--     config (FR-042). Nothing is written during a trial (FR-023).
--   * Facts the Lua can't see (disabled screens and mirrors are not in hl.get_monitors(), which is also
--     empty on the session's first read; config errors are invisible here: S5, S6, S11) come from a
--     helper process, `yorha displays sync`, asked with hl.exec_cmd. It writes a file this side reads
--     (S12). Never hyprctl from in here (it would block the compositor), never eval from the helper
--     (eval, repl and dispatch empty the `configerrors` the shell's file rule reads).
--   * Limits: 250 ms per eval/repl, 50 ms per callback; a reload resets every global, timer and
--     handler, which is what ends a trial on reload (FR-024, S4d).
-- Front 0 (T004) is the frozen API with the basics real; front A completes the trial, the file rule
-- and the sets (T016 to T018).

-- Read twice in one load of the config (two include lines): the second one does nothing.
if YORHA_DISPLAYS and YORHA_DISPLAYS.real_monitor then return end
YORHA_DISPLAYS = {}
local Y = YORHA_DISPLAYS

-- The contract's version, not the package's: the shell enables Apply only when it matches (FR-027).
-- It goes up when this API or the shape of status() changes.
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
-- Older formats convert here, in memory, and are written in the new one at the next Keep (principle III).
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

-- --- screens --------------------------------------------------------------------------------------
-- A screen, as this file uses it: { id, name, description, make, model, serial, enabled, mirror (the
-- source's name, or ""), visible (in hl.get_monitors), x, y, width, height, hz, scale, transform,
-- modes = { { w, h, hz, preferred } } }.
local function embedded(name) return name:match("^eDP%-") ~= nil or name:match("^LVDS%-") ~= nil or name:match("^DSI%-") ~= nil end
Y.seen = {}                     -- name → the last screen seen, for one this side turned off
local function plain(m)
  local modes = {}
  for _, md in ipairs(list(m.available_modes)) do
    modes[#modes + 1] = { w = md.width, h = md.height, hz = md.refresh_rate, preferred = md.preferred == true }
  end
  return { name = m.name, description = m.description or "", serial = m.serial or "", make = "", model = "",
           x = m.x or 0, y = m.y or 0, width = m.width or 0, height = m.height or 0, hz = m.refresh_rate or 0,
           scale = m.scale or 1, transform = m.transform or 0, modes = modes, enabled = true, mirror = "", visible = true }
end
-- What the Lua sees by itself: the screens that are on and not mirroring.
function Y.visible()
  local out = {}
  local ok, l = pcall(hl.get_monitors)
  if not ok or type(l) ~= "table" then return out end
  for _, m in ipairs(l) do
    local ok2, p = pcall(plain, m)
    if ok2 and type(p.name) == "string" then out[#out + 1] = p; Y.seen[p.name] = p end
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
    if type(f) == "table" and type(f.name) == "string" then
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

-- --- the person's rules ---------------------------------------------------------------------------
local function matches(sel, m)
  if type(sel) ~= "string" or sel == "" then return false end
  if sel == m.name then return true end
  local d = sel:match("^desc:(.*)$")
  return d ~= nil and d ~= "" and m.description ~= "" and m.description:sub(1, #d) == d
end
-- The rule of the person's that holds for a screen, as Hyprland decides (S1b, c, e): the last specific
-- rule that matches (by port or by desc: prefix), merged with the earlier ones of the same selector;
-- without one, the fallback "". (rule, "name" | "desc" | "fallback") or (nil, "none").
function Y.person_rule_for(m)
  local best, how, fb
  for _, r in ipairs(Y.rules) do
    if r.output == "" then fb = r
    elseif matches(r.output, m) then best, how = r, (r.output == m.name and "name" or "desc") end
  end
  local pick = best or fb
  if not pick then return nil, "none" end
  local eff = {}
  for _, r in ipairs(Y.rules) do
    if r.output == pick.output then for k, v in pairs(r) do eff[k] = v end end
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
local function emit(rule, name)
  track(rule, name)
  local ok, err = pcall(real_monitor, rule)
  if not ok then Y.emit_error = { at = os.time(), output = name, error = tostring(err) } end
  return ok
end
Y.emit = emit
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
Y.pending = {}                  -- port name → { m, saved, covered }: saved screens of this set, at load
local function emit_uncovered()
  for name, p in pairs(Y.pending) do
    if not p.covered then emit(Y.rule_for(p.m, p.saved), name); p.covered = true end
  end
end
hl.monitor = function(t)
  if type(t) ~= "table" then return real_monitor(t) end
  if Y.load_phase then Y.rules[#Y.rules + 1] = copy(t)
  elseif #Y.late_rules < 64 then Y.late_rules[#Y.late_rules + 1] = copy(t) end
  if not Y.load_phase then return real_monitor(t) end
  if t.output == "" then
    -- the fallback: forwarded, then the saved screens no specific rule reached, by name
    local r = real_monitor(t)
    emit_uncovered()
    return r
  end
  local hit = {}
  for name, p in pairs(Y.pending) do if matches(t.output, p.m) then hit[#hit + 1] = name end end
  if #hit == 1 then
    local p = Y.pending[hit[1]]
    local merged = copy(t)
    for k, v in pairs(p.saved) do merged[k] = v end
    p.covered = true
    track(merged, hit[1])
    return real_monitor(merged)
  end
  -- Two screens one desc: rule catches (twins, FR-044): each gets its own rule by name, right after.
  local r = real_monitor(t)
  for _, name in ipairs(hit) do local p = Y.pending[name]; emit(Y.rule_for(p.m, p.saved), name); p.covered = true end
  return r
end
hl.workspace_rule = function(t)
  if type(t) == "table" and Y.load_phase then Y.ws_rules[#Y.ws_rules + 1] = copy(t) end
  return real_ws_rule(t)
end

-- The arrangement saved for a set, or nil.
local function saved_set(key)
  local sets = Y.state and Y.state.sets
  local s = type(sets) == "table" and sets[key] or nil
  return type(s) == "table" and s or nil
end
local function saved_of(set, m)
  local sv = set and type(set.screens) == "table" and set.screens[m.id] or nil
  if type(sv) ~= "table" then return nil end
  local c = Y.clean(sv)
  return c and next(c) ~= nil and c or nil
end

-- Apply the set's saved arrangement now (login, a screen coming or going). Nothing saved for the set:
-- nothing applied (FR-047 and the never-seen set are front A's). Never all screens off (FR-049): then
-- the built-in one, or the first, stays on at its preferred mode.
function Y.restore(why)
  local t0 = now_ms()
  local mons = Y.known()
  local key = Y.set_key(mons)
  local set = saved_set(key)
  local plan, changes = {}, {}
  if set then
    for _, m in ipairs(mons) do
      local sv = saved_of(set, m)
      if sv then plan[#plan + 1] = { m = m, saved = sv }; changes[m.name] = sv end
    end
  end
  if #plan > 0 and Y.all_off(mons, changes) then
    local keep = mons[1]
    for _, m in ipairs(mons) do if m.embedded then keep = m break end end
    local fixed = false
    for _, p in ipairs(plan) do
      if p.m.name == keep.name then p.saved = copy(p.saved); p.saved.disabled = false; p.saved.mirror = "none"; p.saved.mode = "preferred"; fixed = true end
    end
    if not fixed then plan[#plan + 1] = { m = keep, saved = { disabled = false, mirror = "none", mode = "preferred" } } end
  end
  local n = 0
  for _, p in ipairs(plan) do if emit(Y.rule_for(p.m, p.saved), p.m.name) then n = n + 1 end end
  Y.last_restore = { why = why, at = os.time(), rules = n, ms = now_ms() - t0, set = key }
  return n
end

-- --- the trial (FR-018 to FR-025) -------------------------------------------------------------------
Y.trial = nil
local function mode_of(m) return string.format("%dx%d@%.3f", m.width, m.height, m.hz) end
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
  if tr.timer then pcall(function() tr.timer:set_enabled(false) end) end
  Y.last_trial_end = { why = why, at = os.time() }
  return true
end
-- Back to the state before the Apply, for every screen the trial changed. "ok", or "error: no trial …".
function Y.revert(why)
  local tr = Y.trial
  if not tr then return "error: no trial (reverted or none)" end
  Y.end_trial(why or "revert")
  local by = {}
  for _, m in ipairs(Y.known()) do by[m.name] = m end
  local n = 0
  for name in pairs(tr.arrangement) do
    local s = tr.snapshot[name]
    local m = by[name] or (s and s.m)
    if s and m and (by[name] or Y.hidden[name]) then
      if emit(Y.rule_for(m, s.fields), name) then n = n + 1 end
    end
  end
  Y.last_revert = { why = why or "revert", at = os.time(), rules = n }
  return "ok"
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
  if Y.trial then Y.revert("new trial") end
  local mons = Y.known()
  local by = {}
  for _, m in ipairs(mons) do by[m.name] = m end
  local changes, any = {}, false
  for name, f in pairs(screens) do
    if type(name) ~= "string" or not by[name] then return "error: unknown screen " .. tostring(name) end
    local c, bad = Y.clean(f)
    if not c then return "error: " .. name .. ": " .. bad end
    if type(c.mirror) == "string" and c.mirror ~= "none" and not by[c.mirror] then return "error: unknown screen " .. c.mirror end
    changes[name] = c; any = true
  end
  if main ~= nil and not (type(main) == "string" and by[main]) then return "error: unknown main screen " .. tostring(main) end
  if not any and main == nil then return "error: nothing to apply" end
  if Y.all_off(mons, changes) then return "error: all screens would be off" end
  local tr = { snapshot = Y.snapshot(mons), arrangement = changes, main = main, ms = ms, since = now_ms(),
               deadline = os.time() + math.ceil(ms / 1000), set = (Y.set_key(mons)), forget = false }
  tr.timer = hl.timer(function() if Y.trial == tr then Y.revert("timeout") end end, { timeout = ms, type = "oneshot" })
  Y.trial = tr
  local n = 0
  for _, m in ipairs(mons) do
    local c = changes[m.name]
    if c and emit(Y.rule_for(m, c), m.name) then n = n + 1 end
  end
  return "ok " .. n
end
-- Keep (FR-021): the clock is cancelled first; then the trial's fields are saved in this set only
-- (FR-045), over what was saved, in one atomic write. "ok", or "error: …" (the arrangement still holds
-- for this session; the file stays as it was).
function Y.keep()
  local tr = Y.trial
  if not tr then return "error: no trial (reverted or none)" end
  Y.end_trial("keep")
  if Y.state_error and Y.state_error:match("^newer") then return "error: not saved: " .. Y.state_error end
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
    for name, c in pairs(tr.arrangement) do
      local id = id_of[name]
      if id then
        local cur = type(set.screens[id]) == "table" and set.screens[id] or {}
        for k, v in pairs(c) do cur[k] = v end
        set.screens[id] = cur
      end
    end
    if tr.main and id_of[tr.main] then set.main = id_of[tr.main] end
    st.sets[tr.set] = set
  end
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
-- `yorha displays sync <token>` reads, in this order, configerrors, monitors all, workspacerules and
-- cursor:default_monitor, and leaves $XDG_RUNTIME_DIR/yorha-shell/displays-sync.lua by mv. This side
-- looks for it every 100 ms, up to 2 s, and takes it when it carries the token it asked with.
Y.facts = nil
Y.sync_state = { status = "none" }
local after_sync
local function poll(token, n)
  hl.timer(function()
    local w = Y.sync_wait
    if not w or w.token ~= token then return end
    local text = read_file(Y.sync_path)
    if text and text:find(token, 1, true) then
      Y.sync(text, token)
      Y.sync_wait = nil
      after_sync(w.why)
    elseif n >= 20 then
      Y.sync_wait = nil
      Y.sync_state = { status = "timeout", at = os.time(), why = w.why }
      after_sync(w.why)
    else
      poll(token, n + 1)
    end
  end, { timeout = 100, type = "oneshot" })
end
function Y.request_sync(why)
  Y.sync_seq = (Y.sync_seq or 0) + 1
  local token = string.format("t%d-%d", os.time(), Y.sync_seq)
  Y.sync_wait = { token = token, why = why, t0 = now_ms() }
  local ok = pcall(hl.exec_cmd, Y.helper .. " " .. token)
  if not ok then
    Y.sync_wait = nil
    Y.sync_state = { status = "error: hl.exec_cmd failed", at = os.time(), why = why }
    after_sync(why)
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
  f.config_errors = errors          -- FR-035: with errors the file rule compares nothing (front A)
  Y.facts = f
  Y.sync_state = { status = "ok", at = os.time(), ms = w0 and (now_ms() - w0) or nil, errors = #errors }
  return "ok"
end
-- What a sync was for. Front 0: a screen came or went → restore that set. (On reload and at login the
-- facts feed the file rule and the set check, front A.)
after_sync = function(why)
  if why == "hotplug" then Y.restore("hotplug") end
end

-- --- status() (the adapter reads it; contracts/adaptador.md) ---------------------------------------
local function logical(m)
  local s = (type(m.scale) == "number" and m.scale > 0) and m.scale or 1
  local lw, lh = math.floor(m.width / s + 0.5), math.floor(m.height / s + 0.5)
  if m.transform % 2 == 1 then lw, lh = lh, lw end
  return lw, lh
end
function Y.status()
  local mons = Y.known()
  local key, ids = Y.set_key(mons)
  local set = saved_set(key)
  local screens = arr()
  for _, m in ipairs(mons) do
    local fr, how = Y.person_rule_for(m)
    local modes = arr()
    for _, md in ipairs(m.modes) do modes[#modes + 1] = { w = md.w, h = md.h, hz = md.hz, preferred = md.preferred } end
    local lw, lh = logical(m)
    screens[#screens + 1] = {
      id = m.id, name = m.name, description = m.description, make = m.make, model = m.model, serial = m.serial,
      embedded = m.embedded, enabled = m.enabled, mirrorOf = m.mirror, visible = m.visible,
      mode = { w = m.width, h = m.height, hz = m.hz }, modes = modes, scale = m.scale, transform = m.transform,
      x = m.x, y = m.y, lw = lw, lh = lh,
      saved = saved_of(set, m),
      fileRule = (how == "name" or how == "desc") and { output = fr.output, how = how, fields = fr } or nil,
      substitute = nil,
    }
  end
  local tr = Y.trial
  local stateFile = "ok"
  if Y.state_error then stateFile = Y.state_error:match("^(%a+)") or "unreadable" end
  return json({
    available = true, version = Y.version,
    set = { key = key, ids = arr(ids) },
    screens = screens,
    main = set and type(set.main) == "string" and set.main or "",
    trial = tr and { deadline = tr.deadline, remaining_ms = math.max(0, tr.since + tr.ms - now_ms()), ms = tr.ms,
                     arrangement = tr.arrangement, main = tr.main, since = tr.since, forget = tr.forget } or nil,
    lastRestore = Y.last_restore, lastRevert = Y.last_revert, lastTrialEnd = Y.last_trial_end, emitError = Y.emit_error,
    stateFile = stateFile, stateError = Y.state_error or "",
    sync = Y.sync_state,
    base = { monitors = arr(Y.rules), workspaces = arr(Y.ws_rules) }, lateRules = #Y.late_rules,
    loadPhase = Y.load_phase, session = Y.session,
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
local function remember_pointer()
  if Y.hp_pointer then return end
  local okp, pos = pcall(hl.get_cursor_pos)
  local oka, act = pcall(function() local m = hl.get_active_monitor(); return m and m.name end)
  if okp and pos then Y.hp_pointer = { x = pos.x, y = pos.y, monitor = oka and act or nil } end
end
hl.on("monitor.added", remember_pointer)
hl.on("monitor.removed", remember_pointer)
function Y.restore(why)
  local n = base_restore(why)
  -- at login and on reload the main waits for the helper's facts (its base is compared first). A
  -- screen that comes in the first seconds of the session is still the login (a cable's link, the
  -- lab's headless): the pointer goes to the main then too, never later (FR-055).
  if why ~= "start" and why ~= "reload" then
    local port = saved_main_port()
    local early = Y.started_at and now_ms() - Y.started_at < 10000
    if port then Y.apply_main(port, early and "start" or why) end
    local hp = Y.hp_pointer
    Y.hp_pointer = nil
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
  Y.request_sync("reload")
end)
-- Login (Q3): the first read saw no screen (S11), so the set is restored here, once.
hl.on("hyprland.start", function()
  Y.load_phase = false
  Y.restore("start")
  Y.request_sync("start")
end)
-- A screen comes or goes: the trial ends with nothing kept (FR-025); 1 s with no other screen event,
-- then the new set is confirmed by the helper and restored (FR-046).
local function hotplug(kind)
  return function(m)
    local ok, name = pcall(function() return m.name end)
    name = ok and name or nil
    if name and Y.expect[name] and now_ms() <= Y.expect[name] then return end
    if name and kind == "removed" then Y.hidden[name] = nil end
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
  local set = saved_set((Y.set_key(mons)))
  if set then
    for _, m in ipairs(mons) do
      local sv = saved_of(set, m)
      if sv then Y.pending[m.name] = { m = m, saved = sv, covered = false } end
    end
  end
end
