#!/usr/bin/env bash
# Smoke test — everything that can be checked without a terminal.
#
#   bash test/smoke.sh            # with the bash on your PATH
#   /bin/bash test/smoke.sh       # e.g. the bash 3.2 that macOS ships
#
# The engine is run with the same bash that runs this file.

set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENGINE="${ROOT}/toolbox.sh"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/toolbox-test.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

pass=0
fail=0

check() {   # check <name> <expected> <actual>
  if [[ "$2" == "$3" ]]; then
    pass=$(( pass + 1 ))
    printf '  ok    %s\n' "$1"
  else
    fail=$(( fail + 1 ))
    printf '  FAIL  %s\n        expected: %s\n        actual:   %s\n' "$1" "$2" "$3"
  fi
}

contains() {   # contains <name> <needle> <haystack>
  if [[ "$3" == *"$2"* ]]; then
    pass=$(( pass + 1 ))
    printf '  ok    %s\n' "$1"
  else
    fail=$(( fail + 1 ))
    printf '  FAIL  %s\n        missing: %s\n        in:      %s\n' "$1" "$2" "$3"
  fi
}

echo "bash ${BASH_VERSION}"

# ─── command mode ────────────────────────────────────────────────────
out=$("$BASH" "$ENGINE" --version)
contains "--version" "cli-toolbox " "$out"

out=$("$BASH" "$ENGINE" --help)
contains "--help" "Usage:" "$out"

out=$(cd "$TMP" && "$BASH" "$ENGINE" --list)
check "empty toolbox has only Exit" " 1  🚪  Exit  q / Esc" "$out"

out=$("$BASH" "$ENGINE" --list "${ROOT}/examples")
contains "example: first item"        " 1  📦  Disk usage" "$out"
contains "example: plugin item"       "👋  Say hello" "$out"
contains "example: Exit is last"      " 6  🚪  Exit" "$out"
contains "example: side panel"        "Tab  PLUGINS  (hello" "$out"

"$BASH" "$ENGINE" "${TMP}/nope" >/dev/null 2>&1
check "missing Toolboxfile fails" "1" "$?"

"$BASH" "$ENGINE" --bogus >/dev/null 2>&1
check "unknown option fails" "2" "$?"

# ─── library mode ────────────────────────────────────────────────────
mkdir -p "${TMP}/ws/toolbox.d" "${TMP}/other"

cat > "${TMP}/ws/toolbox.d/once.sh" << 'PLUGIN'
ONCE_COUNT=$(( ${ONCE_COUNT:-0} + 1 ))
toolbox_plugin dep
toolbox_item "🔧" "From plugin" "loaded ${ONCE_COUNT}x" true
PLUGIN
cat > "${TMP}/ws/toolbox.d/dep.sh" << 'PLUGIN'
DEP_LOADED=yes
PLUGIN
cat > "${TMP}/other/far.sh" << 'PLUGIN'
toolbox_item "🛰" "From elsewhere" "" true
PLUGIN

cat > "${TMP}/ws/run.sh" << SCRIPT
set -uo pipefail
source "${ENGINE}"
TOOLBOX_NAME="T1"
toolbox_item "🅰" "First" "with a description" echo first
toolbox_plugin once once
toolbox_plugin once
toolbox_item "" "No icon, ščť" "" echo "two words" 'it'"'"'s'
echo "dir=\${TOOLBOX_DIR}"
echo "dep=\${DEP_LOADED:-no} count=\${ONCE_COUNT}"
echo "running=\${TOOLBOX_RUNNING}"
eval "\${_TB_CMDS[2]}"
TOOLBOX_LIST=1
toolbox_run
toolbox_run
echo "after-run"
SCRIPT

out=$("$BASH" "${TMP}/ws/run.sh" 2>&1)
contains "library: TOOLBOX_DIR is the script's directory" "dir=$(cd "${TMP}/ws" && pwd)" "$out"
contains "library: plugin loaded once, dependency too"    "dep=yes count=1" "$out"
contains "library: TOOLBOX_RUNNING exported"              "running=1" "$out"
contains "library: command arguments keep their quoting"  "two words it's" "$out"
contains "library: rows in the order they were added"     " 1  🅰  First" "$out"
contains "library: description shown"                     "First         with a description" "$out"
contains "library: plugin row"                            " 2  🔧  From plugin   loaded 1x" "$out"
contains "library: non-ASCII label"                       " 3      No icon, ščť" "$out"
contains "library: Exit is last"                          " 4  🚪  Exit" "$out"
contains "library: toolbox_run returns to the script"     "after-run" "$out"
check    "library: second toolbox_run is a no-op" "1" "$(grep -c 'Exit' <<< "$out")"

cat > "${TMP}/ws/path.sh" << SCRIPT
set -uo pipefail
source "${ENGINE}"
TOOLBOX_PLUGIN_PATH="${TMP}/nowhere:${TMP}/other"
toolbox_plugin far || exit 7
toolbox_plugin missing 2>/dev/null || echo "missing-rc=\$?"
TOOLBOX_LIST=1 toolbox_run
SCRIPT

out=$("$BASH" "${TMP}/ws/path.sh" 2>&1)
contains "plugin path: found in a later directory" "🛰  From elsewhere" "$out"
contains "plugin path: a missing plugin returns 1" "missing-rc=1" "$out"

cat > "${TMP}/ws/hooks.sh" << SCRIPT
set -uo pipefail
source "${ENGINE}"
fzf() { echo "fzf-called"; return 130; }
first()  { echo "hook-1 \$1"; }
second() { echo "hook-2"; return 5; }
toolbox_on_start first "an arg"
toolbox_on_start second
toolbox_run
echo "rc=\$?"
SCRIPT

out=$("$BASH" "${TMP}/ws/hooks.sh" 2>&1)
contains "start hooks: run in order with their arguments" "hook-1 an arg" "$out"
contains "start hooks: a failing hook stops the toolbox"  "rc=5" "$out"
check    "start hooks: the menu never opened" "0" "$(grep -c 'fzf-called' <<< "$out")"

# ─── helpers ─────────────────────────────────────────────────────────
cat > "${TMP}/ws/helpers.sh" << SCRIPT
set -uo pipefail
source "${ENGINE}"
short_path "\$HOME/x/y"; echo
short_path "/opt/x"; echo
render_logo_text "ab" | wc -l | tr -d ' '
render_logo_text "I" | head -1
padded_line 6 "abcdefghij"; echo "|"
SCRIPT

out=$("$BASH" "${TMP}/ws/helpers.sh" 2>&1)
contains "short_path: home becomes ~"       "~/x/y" "$out"
contains "short_path: other paths untouched" "/opt/x" "$out"
contains "logo: six rows"                    "6" "$out"
contains "logo: glyph row"                   "██╗" "$out"
contains "padded_line: truncates"            "abcd..|" "$out"

echo ""
echo "${pass} passed, ${fail} failed"
(( fail == 0 ))
