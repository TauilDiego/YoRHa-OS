# shellcheck shell=bash
# `yorha displays sync|forget|dump` (spec 018, contracts/ipc.md and contracts/lado-do-compositor.md).
#   sync [token]  the helper of the compositor side (system/hypr/yorha-displays.lua): Hyprland asks for
#                 it with hl.exec_cmd, because the Lua there can't see disabled screens, mirrors or config
#                 errors, and must not run hyprctl itself. It reads, in this order, configerrors (first:
#                 nothing before it may empty them), monitors all, workspacerules and
#                 cursor:default_monitor, and leaves them as a Lua table in
#                 $XDG_RUNTIME_DIR/<name>/displays-sync.lua, by mv. It never calls eval, repl nor dispatch,
#                 which empty the configerrors the shell's file rule reads (spec 019). Spec 017 (the lid)
#                 adds, after those four: `hyprctl devices -j` (the lid switch's name, where the Lua has no
#                 hl.get_devices) and logind's LidClosed (busctl), so a session that starts with the lid
#                 closed follows the lid's rule from the start (FR-045).
#   lid [token]   logind's LidClosed alone, in $XDG_RUNTIME_DIR/<name>/lid-logind.lua (by mv): the compositor side
#                 asks for it every few seconds while it thinks the lid is closed, so a lid opened while the seat
#                 was off (the switch event lost, spec 017 FR-089) is seen. Read only; no hyprctl at all.
#   forget        sets the saved arrangements aside (displays.lua → displays.lua.bak), with no compositor
#                 and no shell, e.g. from a TTY; the person's rules hold from the next login or reload (FR-028).
#   dump          the compositor side's status(), as JSON, for tests with the shell down.

displays_state_file() { printf '%s/displays.lua' "$YORHA_STATE"; }
displays_sync_file() { printf '%s/%s/displays-sync.lua' "${XDG_RUNTIME_DIR:-/tmp}" "$YORHA_NAME"; }

# JSON as hyprctl prints it → a Lua table constructor, by a byte-wise state machine: strings are copied
# with their escapes turned into Lua's (\uXXXX → \u{XXXX}, \/ → /), [ and { → {, ] and } → }, "k": →
# ["k"]=, null → nil. Anything else outside a string that isn't a number, true, false or a comma fails
# (exit 3). The result is data only: the compositor side loads it with load(text, …, "t", {}).
DISPLAYS_JSON_TO_LUA='
BEGIN { instr = 0; esc = 0; buf = ""; pend = ""; bad = 0 }
{
  line = $0 "\n"; n = length(line)
  for (i = 1; i <= n; i++) {
    c = substr(line, i, 1)
    if (instr) {
      if (esc) {
        esc = 0
        if (c == "u") {
          hex = substr(line, i + 1, 4)
          if (hex !~ /^[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]$/) { bad = 1; exit 3 }
          buf = buf "\\u{" hex "}"; i += 4
        } else if (c == "/") buf = buf "/"
        else if (c ~ /^["\\bfnrt]$/) buf = buf "\\" c
        else { bad = 1; exit 3 }
        continue
      }
      if (c == "\\") { esc = 1; continue }
      if (c == "\"") { instr = 0; pend = "\"" buf "\""; buf = ""; continue }
      buf = buf c
      continue
    }
    if (c == " " || c == "\t" || c == "\r" || c == "\n") continue
    if (pend != "") {
      if (c == ":") { printf "[%s]=", pend; pend = ""; continue }
      printf "%s", pend; pend = ""
    }
    if (c == "\"") { instr = 1; continue }
    if (c == "[" || c == "{") { printf "{"; continue }
    if (c == "]" || c == "}") { printf "}"; continue }
    if (substr(line, i, 4) == "null") { printf "nil"; i += 3; continue }
    if (substr(line, i, 4) == "true") { printf "true"; i += 3; continue }
    if (substr(line, i, 5) == "false") { printf "false"; i += 4; continue }
    if (c ~ /^[-+0-9.eE,]$/) { printf "%s", c; continue }
    bad = 1; exit 3
  }
}
END { if (bad) exit 3; if (pend != "") printf "%s", pend; if (instr) exit 3 }'

# One hyprctl reply as Lua, or nil when it failed or wasn't JSON.
displays_lua_of() {
    local reply lua
    reply=$(timeout 5 hyprctl "$@" 2>/dev/null) || { printf 'nil'; return 0; }
    [[ -n $reply ]] || { printf 'nil'; return 0; }
    lua=$(printf '%s\n' "$reply" | LC_ALL=C awk "$DISPLAYS_JSON_TO_LUA") || { printf 'nil'; return 0; }
    printf '%s' "${lua:-nil}"
}

# logind's LidClosed (spec 017): true, false, or nil when logind doesn't answer. Read only.
displays_lid_closed() {
    local v
    v=$(timeout 2 busctl --system get-property org.freedesktop.login1 /org/freedesktop/login1 \
        org.freedesktop.login1.Manager LidClosed 2>/dev/null) || { printf 'nil'; return 0; }
    case $v in
        "b true") printf 'true' ;;
        "b false") printf 'false' ;;
        *) printf 'nil' ;;
    esac
}

cmd_displays_sync() {
    local token=${1:-} session=${HYPRLAND_INSTANCE_SIGNATURE:-} file dir tmp errors monitors wsrules cursor devices lid
    [[ -z $token || $token =~ ^[A-Za-z0-9_-]{1,64}$ ]] || yorha_fail "displays sync: a token is letters, digits, - and _"
    [[ $session =~ ^[A-Za-z0-9_]+$ ]] || yorha_fail "displays sync: not in a Hyprland session"
    command -v hyprctl >/dev/null || yorha_fail "displays sync: hyprctl not found"
    # configerrors first: what comes after must not be able to change what it says.
    errors=$(displays_lua_of configerrors -j)
    monitors=$(displays_lua_of monitors all -j)
    wsrules=$(displays_lua_of workspacerules -j)
    cursor=$(displays_lua_of getoption -j cursor:default_monitor)
    devices=$(displays_lua_of devices -j)
    lid=$(displays_lid_closed)
    [[ $monitors != nil ]] || yorha_fail "displays sync: hyprctl monitors all -j didn't answer"
    file=$(displays_sync_file)
    dir=${file%/*}
    mkdir -p -m 700 "$dir"
    tmp=$(mktemp "$dir/.displays-sync.XXXXXX")
    printf 'return {\n  session = "%s",\n  token = "%s",\n  t = %s,\n  errors = %s,\n  monitors = %s,\n  workspace_rules = %s,\n  cursor_default_monitor = %s,\n  devices = %s,\n  lid_closed = %s,\n}\n' \
        "$session" "$token" "$(date +%s)" "$errors" "$monitors" "$wsrules" "$cursor" "$devices" "$lid" > "$tmp"
    mv -f -- "$tmp" "$file"
}

cmd_displays_lid() {
    local token=${1:-} session=${HYPRLAND_INSTANCE_SIGNATURE:-} file dir tmp
    [[ -z $token || $token =~ ^[A-Za-z0-9_-]{1,64}$ ]] || yorha_fail "displays lid: a token is letters, digits, - and _"
    [[ $session =~ ^[A-Za-z0-9_]+$ ]] || yorha_fail "displays lid: not in a Hyprland session"
    file="${XDG_RUNTIME_DIR:-/tmp}/$YORHA_NAME/lid-logind.lua"
    dir=${file%/*}
    mkdir -p -m 700 "$dir"
    tmp=$(mktemp "$dir/.lid-logind.XXXXXX")
    printf 'return { session = "%s", token = "%s", t = %s, lid_closed = %s }\n' \
        "$session" "$token" "$(date +%s)" "$(displays_lid_closed)" > "$tmp"
    mv -f -- "$tmp" "$file"
}

cmd_displays_forget() {
    local f
    f=$(displays_state_file)
    if [[ ! -e $f ]]; then
        yorha_say "nothing is saved about the displays"
        return 0
    fi
    mv -f -- "$f" "$f.bak"
    yorha_say "the saved display arrangements are set aside in $f.bak; your config's rules hold from the next login or reload"
}

cmd_displays_dump() {
    local out
    [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] || yorha_fail "displays dump: not in a Hyprland session"
    command -v hyprctl >/dev/null || yorha_fail "displays dump: hyprctl not found"
    out=$(timeout 5 hyprctl repl 'return YORHA_DISPLAYS and YORHA_DISPLAYS.status and YORHA_DISPLAYS.status() or "null"' 2>&1) \
        || yorha_fail "displays dump: hyprctl repl failed: $out"
    out=${out%$'\n'}
    if [[ -z $out || $out == null || $out == nil ]]; then
        yorha_fail "displays dump: the DISPLAYS tab's compositor side isn't loaded (the include line at the top of hyprland.lua, then a reload)"
    fi
    printf '%s\n' "$out"
}

cmd_displays() {
    case ${1:-} in
        sync) shift; cmd_displays_sync "$@" ;;
        lid) shift; cmd_displays_lid "$@" ;;
        forget) cmd_displays_forget ;;
        dump) cmd_displays_dump ;;
        *) usage ;;
    esac
}
