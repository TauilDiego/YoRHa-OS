# shellcheck shell=bash
# The shell's system dependencies (spec 014, FR-002, research R3): which are missing, and installing
# them only after the person says yes. Sourced after name.sh and common.sh.
#
# A manifest line may carry a minimum version: "quickshell>=0.3.1  required  ...". Only ">=" is
# understood. The version rule refuses only a version known to be below the minimum:
#   - the package itself (or a provider that states a version) satisfies the minimum: fine;
#   - the package itself, or a provider that states a version, is below it: too old (a required one
#     stops, like a missing one; it is never offered to pacman, the person updates the system);
#   - a provider that states no version (quickshell-git: provides=(quickshell)), or pacman cannot
#     answer: unknown, a warning and on (pacman -T 'quickshell>=0.3.1' would refuse those).
# Test hooks (the lab): YORHA_TEST_DEPS_FLOOR="<package>>=<version>" replaces that package's minimum,
# so the refusal can be shown on a machine whose version is fine; YORHA_TEST_DEPS_ADD="<a manifest
# line>" adds one line (an optional package that does not exist, to show that the required ones
# install anyway).

# The manifest ($1) as it is read: its lines, plus the test line.
yorha_deps_lines() {
    cat "$1"
    [[ -z ${YORHA_TEST_DEPS_ADD:-} ]] || printf '%s\n' "$YORHA_TEST_DEPS_ADD"
}

# The manifest's ($1) entries of one kind ($2: required|optional), one per line: the first field, with
# its minimum version if it has one.
yorha_deps_entries() {
    local e floor=${YORHA_TEST_DEPS_FLOOR:-}
    while read -r e; do
        [[ -n $floor && ${e%%[<>=]*} == "${floor%%[<>=]*}" ]] && e=$floor
        printf '%s\n' "$e"
    done < <(yorha_deps_lines "$1" | awk -v k="$2" '!/^[[:space:]]*(#|$)/ && $2 == k { print $1 }')
}

# Missing packages of the manifest ($1), of one kind ($2), one per line (by name: a package that is
# there but too old is yorha_deps_old's).
yorha_deps_missing() {
    local pkgs
    mapfile -t pkgs < <(yorha_deps_entries "$1" "$2" | sed 's/[<>=].*//')
    ((${#pkgs[@]})) || return 0
    pacman -T -- "${pkgs[@]}" || true
}

# Installed packages of the manifest ($1), of one kind ($2), that may not meet their minimum version,
# one per line: "<package> old|unknown <what is installed>" (see the rule at the top).
yorha_deps_old() {
    local e name min have rc
    while read -r e; do
        name=${e%%[<>=]*}
        [[ $e == "$name>="?* ]] || continue
        min=${e#"$name>="}
        pacman -T -- "$name" >/dev/null 2>&1 || continue      # missing: yorha_deps_missing says so
        rc=0; pacman -T -- "$e" >/dev/null 2>&1 || rc=$?
        ((rc == 0)) && continue
        # pacman -Q resolves a provider too: "quickshell-git 0.3.2.r4.gabc1234-1".
        have=$(pacman -Q -- "$name" 2>/dev/null | head -n1)
        # An unversioned provision never satisfies a versioned dependency, either way: so only a known
        # version satisfies "<min".
        if ((rc == 127)) && pacman -T -- "$name<$min" >/dev/null 2>&1; then
            printf '%s old %s\n' "$name" "${have:-?}"
        else
            printf '%s unknown %s\n' "$name" "${have:-?}"
        fi
    done < <(yorha_deps_entries "$1" "$2")
}

# What a package is for, from the manifest.
yorha_deps_why() {
    yorha_deps_lines "$1" | awk -v p="$2" '{ n = $1; sub(/[<>=].*/, "", n) } n == p { $1 = ""; $2 = ""; sub(/^ +/, ""); print }'
}

# The minimum version of a package ($2) in the manifest ($1), empty if none.
yorha_deps_min() {
    local e
    e=$({ yorha_deps_entries "$1" required; yorha_deps_entries "$1" optional; } | grep -m1 -E "^$2>=") || true
    printf '%s\n' "${e#"$2>="}"
}

# Say what the version check ($3 = its lines) found for one kind ($2) of the manifest ($1); prints the
# names of the packages that are too old.
yorha_deps_say_old() {
    local name state have min
    while read -r name state have; do
        [[ -n $name ]] || continue
        min=$(yorha_deps_min "$1" "$name")
        if [[ $state == old ]]; then
            yorha_say "$name is too old: $have is installed, $YORHA_PRETTY needs $min or newer ($2: $(yorha_deps_why "$1" "$name"))" >&2
            printf '%s\n' "$name"
        else
            yorha_say "warning: cannot tell which version of $name is installed ($have); $YORHA_PRETTY needs $min or newer, going on" >&2
        fi
    done <<<"$3"
}

# Check the manifest ($1) and offer to install what is missing: first the required packages, then,
# in a question of their own, the optional ones (no by default, like Arch's optdepends; one pacman
# transaction each, so a conflict in an optional one, power-profiles-daemon with tlp, never stops the
# required ones). Returns 3 when a required package is still missing (refused, or the install failed)
# or is too old; whatever happens to the optional ones never changes that, they only warn. A too old
# package is never installed here: the person updates the system. $2 = quiet: say nothing when nothing
# is missing (the update; the lists, the questions and the warnings always show).
yorha_deps_ensure() {
    local manifest=$1 req opt p oldreq oldopt
    mapfile -t req < <(yorha_deps_missing "$manifest" required)
    mapfile -t opt < <(yorha_deps_missing "$manifest" optional)
    oldreq=$(yorha_deps_old "$manifest" required)
    oldopt=$(yorha_deps_old "$manifest" optional)
    if ((${#req[@]} + ${#opt[@]} == 0)) && [[ -z $oldreq$oldopt ]]; then
        [[ ${2:-} == quiet ]] || yorha_say "all dependencies are installed"
        return 0
    fi
    if ((${#req[@]})); then
        yorha_say "missing system packages, required:"
        for p in "${req[@]}"; do printf '  %-26s %s\n' "$p" "$(yorha_deps_why "$manifest" "$p")"; done
        if yorha_ask "install them with: sudo pacman -S --needed ${req[*]}?"; then
            if ! sudo pacman -S --needed --noconfirm -- "${req[@]}"; then
                # A stale package database gives 404s; the Arch way is a full upgrade, never -Sy alone.
                yorha_say "pacman could not install them (an old package database is the usual cause)"
                if yorha_ask "update the whole system and install them: sudo pacman -Syu --needed ${req[*]}?"; then
                    sudo pacman -Syu --needed --noconfirm -- "${req[@]}" || true
                fi
            fi
        fi
        mapfile -t req < <(yorha_deps_missing "$manifest" required)
    fi
    if ((${#opt[@]})); then
        yorha_say "missing optional packages (the shell runs without them):"
        for p in "${opt[@]}"; do printf '  %-26s %s\n' "$p" "$(yorha_deps_why "$manifest" "$p")"; done
        if yorha_ask "install the optional ones too: sudo pacman -S --needed ${opt[*]}?"; then
            sudo pacman -S --needed --noconfirm -- "${opt[@]}" \
                || yorha_say "pacman could not install the optional ones (the required ones are not affected)"
        fi
        mapfile -t opt < <(yorha_deps_missing "$manifest" optional)
    fi
    mapfile -t oldreq < <(yorha_deps_say_old "$manifest" required "$oldreq")
    yorha_deps_say_old "$manifest" optional "$oldopt" >/dev/null
    for p in "${opt[@]}"; do yorha_say "without $p: $(yorha_deps_why "$manifest" "$p") will not work"; done
    if ((${#oldreq[@]})); then
        yorha_say "update it (sudo pacman -Syu, or rebuild your -git package), then run this again: ${oldreq[*]}" >&2
    fi
    if ((${#req[@]} + ${#oldreq[@]})); then
        ((${#req[@]})) && yorha_say "still missing, and the shell does not start without them: ${req[*]}"
        return 3
    fi
    return 0
}
