#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════
# cli-toolbox — an empty toolbox for your terminal
# https://github.com/lukas-pastva/cli-toolbox
#
# A full-screen fzf menu under a big ASCII logo. It ships with no tools on
# purpose: every menu item comes from a file of your own, so what your menu
# can do never has to leave your machine.
#
# As a command — the items live in a file called `Toolboxfile`:
#
#     toolbox.sh [Toolboxfile | directory]
#
# As a library — from a script of your own:
#
#     source /path/to/toolbox.sh
#     TOOLBOX_NAME="ACME"
#     toolbox_item "📦" "Disk usage" "df -h" paused df -h
#     toolbox_run
#
# Needs bash 3.2+ and fzf 0.38+. The whole API is described in README.md.
# ═══════════════════════════════════════════════════════════════════════

TOOLBOX_VERSION="0.1.0"

# Sourced (library) or executed (command)?
_TB_SOURCED=0
[[ "${BASH_SOURCE[0]}" != "$0" ]] && _TB_SOURCED=1

# Exported so that a directory hook (direnv, a cd hook, ...) can auto-launch
# a toolbox without launching it again from the shells the toolbox opens:
#   [[ "${TOOLBOX_RUNNING:-}" == 1 ]] || ./toolbox.sh
export TOOLBOX_RUNNING=1

# ─── Settings (set them before toolbox_run) ──────────────────────────
#   TOOLBOX_NAME         the logo and the panel title           (TOOLBOX)
#   TOOLBOX_TITLE        the panel title, if not "<NAME> TOOLBOX"
#   TOOLBOX_DIR          the directory the toolbox belongs to: the directory
#                        of your script (library) or of the Toolboxfile
#   TOOLBOX_PLUGIN_PATH  colon-separated directories searched by
#                        toolbox_plugin
#                        (<TOOLBOX_DIR>/toolbox.d:~/.config/toolbox/plugins)
#   TOOLBOX_LIST         non-empty: print the menu instead of opening it
: "${TOOLBOX_NAME:=TOOLBOX}"
if [[ -z "${TOOLBOX_DIR:-}" ]]; then
  if (( _TB_SOURCED )); then
    TOOLBOX_DIR="$(cd "$(dirname "$0")" 2>/dev/null && pwd)"
  fi
  [[ -n "${TOOLBOX_DIR:-}" ]] || TOOLBOX_DIR="$PWD"
fi

# ═══════════════════════════════════════════════════════════════════════
# UI — colors, messages, the ASCII logo, framed screens, fzf panels
# ═══════════════════════════════════════════════════════════════════════

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
DIM='\033[2m'
NC='\033[0m'

info()  { printf "${CYAN}  ▸ ${NC}%s\n" "$*"; }
ok()    { printf "${GREEN}  ✔ ${NC}%s\n" "$*"; }
warn()  { printf "${YELLOW}  ⚠ ${NC}%s\n" "$*"; }
err()   { printf "${RED}  ✖ ${NC}%s\n" "$*" >&2; }

# short_path <path> — the path with $HOME written as ~
short_path() {
  if [[ "$1" == "$HOME" || "$1" == "$HOME"/* ]]; then
    printf '~%s' "${1#"$HOME"}"
  else
    printf '%s' "$1"
  fi
}

# ─── ASCII logo ──────────────────────────────────────────────────────
# Block letters in the style of the "ANSI Shadow" FIGlet font, spelling out
# TOOLBOX_NAME across the top of every screen. One case branch per glyph and
# no associative arrays, so it also runs on the bash 3.2 that macOS ships.
LOGO_ROWS=6

_glyph() {
  case "$1" in
    A) printf '%s\n' \
      ' █████╗ ' \
      '██╔══██╗' \
      '███████║' \
      '██╔══██║' \
      '██║  ██║' \
      '╚═╝  ╚═╝' ;;
    B) printf '%s\n' \
      '██████╗ ' \
      '██╔══██╗' \
      '██████╔╝' \
      '██╔══██╗' \
      '██████╔╝' \
      '╚═════╝ ' ;;
    C) printf '%s\n' \
      ' ██████╗' \
      '██╔════╝' \
      '██║     ' \
      '██║     ' \
      '╚██████╗' \
      ' ╚═════╝' ;;
    D) printf '%s\n' \
      '██████╗ ' \
      '██╔══██╗' \
      '██║  ██║' \
      '██║  ██║' \
      '██████╔╝' \
      '╚═════╝ ' ;;
    E) printf '%s\n' \
      '███████╗' \
      '██╔════╝' \
      '█████╗  ' \
      '██╔══╝  ' \
      '███████╗' \
      '╚══════╝' ;;
    F) printf '%s\n' \
      '███████╗' \
      '██╔════╝' \
      '█████╗  ' \
      '██╔══╝  ' \
      '██║     ' \
      '╚═╝     ' ;;
    G) printf '%s\n' \
      ' ██████╗ ' \
      '██╔════╝ ' \
      '██║  ███╗' \
      '██║   ██║' \
      '╚██████╔╝' \
      ' ╚═════╝ ' ;;
    H) printf '%s\n' \
      '██╗  ██╗' \
      '██║  ██║' \
      '███████║' \
      '██╔══██║' \
      '██║  ██║' \
      '╚═╝  ╚═╝' ;;
    I) printf '%s\n' \
      '██╗' \
      '██║' \
      '██║' \
      '██║' \
      '██║' \
      '╚═╝' ;;
    J) printf '%s\n' \
      '     ██╗' \
      '     ██║' \
      '     ██║' \
      '██   ██║' \
      '╚█████╔╝' \
      ' ╚════╝ ' ;;
    K) printf '%s\n' \
      '██╗  ██╗' \
      '██║ ██╔╝' \
      '█████╔╝ ' \
      '██╔═██╗ ' \
      '██║  ██╗' \
      '╚═╝  ╚═╝' ;;
    L) printf '%s\n' \
      '██╗     ' \
      '██║     ' \
      '██║     ' \
      '██║     ' \
      '███████╗' \
      '╚══════╝' ;;
    M) printf '%s\n' \
      '███╗   ███╗' \
      '████╗ ████║' \
      '██╔████╔██║' \
      '██║╚██╔╝██║' \
      '██║ ╚═╝ ██║' \
      '╚═╝     ╚═╝' ;;
    N) printf '%s\n' \
      '███╗   ██╗' \
      '████╗  ██║' \
      '██╔██╗ ██║' \
      '██║╚██╗██║' \
      '██║ ╚████║' \
      '╚═╝  ╚═══╝' ;;
    O) printf '%s\n' \
      ' ██████╗ ' \
      '██╔═══██╗' \
      '██║   ██║' \
      '██║   ██║' \
      '╚██████╔╝' \
      ' ╚═════╝ ' ;;
    P) printf '%s\n' \
      '██████╗ ' \
      '██╔══██╗' \
      '██████╔╝' \
      '██╔═══╝ ' \
      '██║     ' \
      '╚═╝     ' ;;
    Q) printf '%s\n' \
      ' ██████╗ ' \
      '██╔═══██╗' \
      '██║   ██║' \
      '██║▄▄ ██║' \
      '╚██████╔╝' \
      ' ╚══▀▀═╝ ' ;;
    R) printf '%s\n' \
      '██████╗ ' \
      '██╔══██╗' \
      '██████╔╝' \
      '██╔══██╗' \
      '██║  ██║' \
      '╚═╝  ╚═╝' ;;
    S) printf '%s\n' \
      '███████╗' \
      '██╔════╝' \
      '███████╗' \
      '╚════██║' \
      '███████║' \
      '╚══════╝' ;;
    T) printf '%s\n' \
      '████████╗' \
      '╚══██╔══╝' \
      '   ██║   ' \
      '   ██║   ' \
      '   ██║   ' \
      '   ╚═╝   ' ;;
    U) printf '%s\n' \
      '██╗   ██╗' \
      '██║   ██║' \
      '██║   ██║' \
      '██║   ██║' \
      '╚██████╔╝' \
      ' ╚═════╝ ' ;;
    V) printf '%s\n' \
      '██╗   ██╗' \
      '██║   ██║' \
      '██║   ██║' \
      '╚██╗ ██╔╝' \
      ' ╚████╔╝ ' \
      '  ╚═══╝  ' ;;
    W) printf '%s\n' \
      '██╗    ██╗' \
      '██║    ██║' \
      '██║ █╗ ██║' \
      '██║███╗██║' \
      '╚███╔███╔╝' \
      ' ╚══╝╚══╝ ' ;;
    X) printf '%s\n' \
      '██╗  ██╗' \
      '╚██╗██╔╝' \
      ' ╚███╔╝ ' \
      ' ██╔██╗ ' \
      '██╔╝ ██╗' \
      '╚═╝  ╚═╝' ;;
    Y) printf '%s\n' \
      '██╗   ██╗' \
      '╚██╗ ██╔╝' \
      ' ╚████╔╝ ' \
      '  ╚██╔╝  ' \
      '   ██║   ' \
      '   ╚═╝   ' ;;
    Z) printf '%s\n' \
      '███████╗' \
      '╚══███╔╝' \
      '  ███╔╝ ' \
      ' ███╔╝  ' \
      '███████╗' \
      '╚══════╝' ;;
    0) printf '%s\n' \
      ' ██████╗ ' \
      '██╔═████╗' \
      '██║██╔██║' \
      '████╔╝██║' \
      '╚██████╔╝' \
      ' ╚═════╝ ' ;;
    1) printf '%s\n' \
      ' ██╗' \
      '███║' \
      '╚██║' \
      ' ██║' \
      ' ██║' \
      ' ╚═╝' ;;
    2) printf '%s\n' \
      '██████╗ ' \
      '╚════██╗' \
      ' █████╔╝' \
      '██╔═══╝ ' \
      '███████╗' \
      '╚══════╝' ;;
    3) printf '%s\n' \
      '██████╗ ' \
      '╚════██╗' \
      ' █████╔╝' \
      ' ╚═══██╗' \
      '██████╔╝' \
      '╚═════╝ ' ;;
    4) printf '%s\n' \
      '██╗  ██╗' \
      '██║  ██║' \
      '███████║' \
      '╚════██║' \
      '     ██║' \
      '     ╚═╝' ;;
    5) printf '%s\n' \
      '███████╗' \
      '██╔════╝' \
      '███████╗' \
      '╚════██║' \
      '███████║' \
      '╚══════╝' ;;
    6) printf '%s\n' \
      ' ██████╗ ' \
      '██╔════╝ ' \
      '███████╗ ' \
      '██╔═══██╗' \
      '╚██████╔╝' \
      ' ╚═════╝ ' ;;
    7) printf '%s\n' \
      '███████╗' \
      '╚════██║' \
      '    ██╔╝' \
      '   ██╔╝ ' \
      '   ██║  ' \
      '   ╚═╝  ' ;;
    8) printf '%s\n' \
      ' █████╗ ' \
      '██╔══██╗' \
      '╚█████╔╝' \
      '██╔══██╗' \
      '╚█████╔╝' \
      ' ╚════╝ ' ;;
    9) printf '%s\n' \
      ' █████╗ ' \
      '██╔══██╗' \
      '╚██████║' \
      ' ╚═══██║' \
      ' █████╔╝' \
      ' ╚════╝ ' ;;
    '_') printf '%s\n' \
      '        ' \
      '        ' \
      '        ' \
      '        ' \
      '███████╗' \
      '╚══════╝' ;;
    '-') printf '%s\n' \
      '        ' \
      '        ' \
      '███████╗' \
      '╚══════╝' \
      '        ' \
      '        ' ;;
    '.') printf '%s\n' \
      '   ' \
      '   ' \
      '   ' \
      '   ' \
      '██╗' \
      '╚═╝' ;;
    ' ') printf '%s\n' \
      '    ' \
      '    ' \
      '    ' \
      '    ' \
      '    ' \
      '    ' ;;
    *) printf '%s\n' \
      '  ' \
      '  ' \
      '  ' \
      '  ' \
      '  ' \
      '  ' ;;
  esac
}

# render_logo_text <text> — any text in the logo font (letters, digits, _ - .)
render_logo_text() {
  local text ch line i r
  text=$(printf '%s' "$1" | tr '[:lower:]' '[:upper:]')
  local rows=("" "" "" "" "" "")
  for (( i = 0; i < ${#text}; i++ )); do
    ch="${text:i:1}"
    local g=()
    while IFS= read -r line; do g+=("$line"); done < <(_glyph "$ch")
    for (( r = 0; r < LOGO_ROWS; r++ )); do
      rows[$r]="${rows[$r]}${g[$r]}"
    done
  done
  printf '%s\n' "${rows[@]}"
}

# The logo on screen. Assign your own LOGO_ROWS-line text to replace it, or
# empty it to have it rebuilt from TOOLBOX_NAME.
TOOLBOX_LOGO=""

build_logo() {
  [[ -n "$TOOLBOX_LOGO" ]] && return
  TOOLBOX_LOGO=$(render_logo_text "$TOOLBOX_NAME")
}

# The logo, or nothing when the terminal has no room to spare for it.
logo_lines() {
  detect_cols
  build_logo
  local first
  first=$(printf '%s' "$TOOLBOX_LOGO" | head -1)
  (( TERM_LINES < 22 )) && return 0
  (( ${#first} > TERM_COLS - 8 )) && return 0
  printf '%s\n' "$TOOLBOX_LOGO"
}

# ─── Framed screens ──────────────────────────────────────────────────
#   section "Title"            clear the screen, open a frame with the logo
#   sline "<icon>" "text"      one line inside the frame
#   sblank                     an empty line inside the frame
#   section_close              close the frame (it always fills the terminal)
#   pause_close                the same, then wait for a key
TERM_COLS=""
TERM_LINES=""
BOX_ROWS=0

# The terminal size is measured once per screen (see _ui_resize).
detect_cols() {
  if [[ -n "$TERM_COLS" && -n "$TERM_LINES" ]]; then return; fi
  local size
  size=$(stty size 2>/dev/null </dev/tty)
  if [[ "$size" =~ ^([0-9]+)\ ([0-9]+)$ ]]; then
    TERM_LINES="${BASH_REMATCH[1]}"
    TERM_COLS="${BASH_REMATCH[2]}"
  fi
  [[ "${TERM_COLS:-0}" -lt 10 ]] && TERM_COLS="${COLUMNS:-80}"
  [[ "${TERM_COLS:-0}" -lt 10 ]] && TERM_COLS=80
  [[ "${TERM_LINES:-0}" -lt 6 ]] && TERM_LINES="${LINES:-24}"
  [[ "${TERM_LINES:-0}" -lt 6 ]] && TERM_LINES=24
  return 0
}

# Measure again: called when a new screen starts, so a resized window is
# picked up between screens.
_ui_resize() {
  TERM_COLS=""
  TERM_LINES=""
  detect_cols
}

box_width() {
  detect_cols
  echo $(( TERM_COLS - 4 ))
}

box_top() {
  local w line
  w=$(box_width)
  line=$(printf '─%.0s' $(seq 1 "$w"))
  printf "${BOLD}${CYAN}  ┌%s┐${NC}\n" "$line"
  BOX_ROWS=1
}

box_bottom() {
  local w line
  w=$(box_width)
  line=$(printf '─%.0s' $(seq 1 "$w"))
  printf "${BOLD}${CYAN}  └%s┘${NC}\n" "$line"
  BOX_ROWS=$(( BOX_ROWS + 1 ))
}

padded_line() {
  local max="$1" text="$2"
  if [[ ${#text} -gt $max ]]; then
    text="${text:0:$(( max - 2 ))}.."
  fi
  local pad=$(( max - ${#text} )) spaces=""
  [[ $pad -gt 0 ]] && spaces=$(printf '%*s' "$pad" "")
  printf '%s%s' "$text" "$spaces"
}

box_line() {
  local w content
  w=$(box_width)
  content=$(padded_line $(( w - 1 )) "$*")
  printf "${BOLD}${CYAN}  │${NC} %s${BOLD}${CYAN}│${NC}\n" "$content"
  BOX_ROWS=$(( BOX_ROWS + 1 ))
}

box_color_line() {
  local color="$1"; shift
  local w content
  w=$(box_width)
  content=$(padded_line $(( w - 1 )) "$*")
  printf "${BOLD}${CYAN}  │${NC} ${color}%s${NC}${BOLD}${CYAN}│${NC}\n" "$content"
  BOX_ROWS=$(( BOX_ROWS + 1 ))
}

section() {
  clear
  _ui_resize
  box_top
  local logo_line
  while IFS= read -r logo_line; do
    [[ -n "$logo_line" ]] && box_color_line "${BOLD}${CYAN}" "  ${logo_line}"
  done < <(logo_lines)
  box_line ""
  box_line "  $1"
  box_line ""
}

# Pads the frame with empty lines so that it always fills the terminal — the
# same full-screen frame the fzf panels use.
section_close() {
  box_line ""
  detect_cols
  while (( BOX_ROWS < TERM_LINES - 2 )); do
    box_line ""
  done
  box_bottom
  BOX_ROWS=0
}

sline() {
  local icon="$1"; shift
  local w text
  w=$(box_width)
  text=$(padded_line $(( w - 4 )) "$*")
  printf "${BOLD}${CYAN}  │${NC} %b %s ${BOLD}${CYAN}│${NC}\n" "$icon" "$text"
  BOX_ROWS=$(( BOX_ROWS + 1 ))
}

sblank() {
  box_line ""
}

# Throw away keys typed before a prompt appeared, so that an impatient Enter
# does not answer the next question. Needs sub-second read timeouts (bash 4+);
# on older bash it does nothing.
flush_input() {
  (( BASH_VERSINFO[0] >= 4 )) || return 0
  while read -r -t 0.05 -n 1000 -s 2>/dev/null </dev/tty; do :; done
  return 0
}

# pause — wait for any key
pause() {
  flush_input
  read -rsn1 -p "  Press any key to continue ..." </dev/tty
  echo ""
}

# pause_close — close the frame with the hint inside it, then wait for a key
pause_close() {
  sblank
  sline "${DIM}⏎${NC}" "Press any key to go back ..."
  section_close
  flush_input
  read -rsn1 </dev/tty
}

# paused <command> [args...] — run a command, then wait for a key. The menu
# is full-screen, so without this the output of a quick command is gone the
# moment it is printed.
paused() {
  "$@"
  local rc=$?
  echo ""
  pause
  return $rc
}

# confirm "Question?" — true on y/Y, false on anything else
confirm() {
  local answer=""
  flush_input
  read -rp "  $1 [y/N] " answer </dev/tty
  [[ "$answer" == [yY]* ]]
}

# ─── Full-screen fzf panels ──────────────────────────────────────────
# Every interactive step — the menu, pickers and text prompts — is one
# full-screen fzf panel with a rounded border labelled UI_TITLE, so all input
# happens inside the frame. Esc always aborts and returns 1, which callers
# turn into "go back".
UI_TITLE=""
UI_RESULT=""
UI_OPTS=()

_ui_opts() {
  UI_OPTS=(
    --layout=reverse
    --height=100%
    --border=rounded
    --border-label=" ${UI_TITLE} "
    --border-label-pos=3
    --no-info
    --no-sort
    --bind=esc:abort,ctrl-c:abort
    --color=header:cyan,prompt:green,pointer:green,marker:green,border:cyan,label:cyan
  )
}

# fzf, with the user's own defaults kept out of the panels.
_ui_fzf() {
  FZF_DEFAULT_COMMAND="" FZF_DEFAULT_OPTS="" FZF_DEFAULT_OPTS_FILE="" fzf "$@"
}

# Header for a panel: the logo, a blank line, then the caller's text.
_ui_header() {
  local text="$1" logo
  logo=$(logo_lines)
  if [[ -n "$logo" ]]; then
    printf '%s\n\n%s\n' "$(printf '%s\n' "$logo" | sed 's/^/  /')" "  ${text}"
  else
    printf '%s\n' "  ${text}"
  fi
}

# ui_select <candidates> <prompt> <header> — pick one line; the choice comes
# back in UI_RESULT, Esc returns 1. UI_EXTRA_OPTS adds fzf options to one
# panel (an extra key binding, a preview); the next ui_select call consumes
# and resets it.
UI_EXTRA_OPTS=()

ui_select() {
  UI_RESULT=""
  local candidates="$1" prompt_text="$2" header_text="$3"
  [[ -z "$candidates" ]] && { UI_EXTRA_OPTS=(); return 1; }
  _ui_resize
  _ui_opts
  local extra=(${UI_EXTRA_OPTS[@]+"${UI_EXTRA_OPTS[@]}"})
  UI_EXTRA_OPTS=()
  local sel
  flush_input
  sel=$(_ui_fzf "${UI_OPTS[@]}" \
    ${extra[@]+"${extra[@]}"} \
    --prompt="  ${prompt_text} > " \
    --header="$(_ui_header "$header_text")" \
    --header-first \
    --query="" <<< "$candidates") || return 1
  [[ -z "$sel" ]] && return 1
  UI_RESULT="$sel"
}

# ui_input <prompt> <header> [prefill] — fzf with no candidates doubles as a
# text prompt: what you type comes back in UI_RESULT, Esc returns 1.
ui_input() {
  UI_RESULT=""
  local prompt_text="$1" header_text="$2" initial="${3:-}"
  _ui_resize
  _ui_opts
  local out rc
  flush_input
  out=$(_ui_fzf "${UI_OPTS[@]}" \
    --print-query \
    --disabled \
    --prompt="  ${prompt_text} > " \
    --header="$(_ui_header "$header_text")" \
    --header-first \
    --query="$initial" </dev/null)
  rc=$?
  # 0 = match accepted, 1 = "no match" (always, with an empty list),
  # 130 = Esc / Ctrl-C.
  (( rc == 0 || rc == 1 )) || return 1
  # Trim surrounding whitespace.
  out="${out#"${out%%[![:space:]]*}"}"
  out="${out%"${out##*[![:space:]]}"}"
  UI_RESULT="$out"
}

# ═══════════════════════════════════════════════════════════════════════
# The toolbox — menu items, plugins, start hooks, the side panel
# ═══════════════════════════════════════════════════════════════════════

_TB_ICONS=(); _TB_LABELS=(); _TB_DESCS=(); _TB_CMDS=()
_TB_START_HOOKS=()
_TB_PLUGINS=" "
_TB_SIDE_TITLE=""; _TB_SIDE_LIST=""; _TB_SIDE_OPEN=""; _TB_SIDE_LABEL=""
_TB_SELECTED=""
_TB_RAN=0

# toolbox_item <icon> <label> <description> <command> [args...]
# Adds a row to the menu; choosing it runs the command in this shell, then
# the menu comes back. Rows appear in the order they were added. Use a "wide"
# emoji without a variation selector as the icon to keep the columns
# straight; the description may be empty.
toolbox_item() {
  if (( $# < 4 )); then
    err "toolbox_item: usage: toolbox_item <icon> <label> <description> <command> [args...]"
    return 2
  fi
  local icon="$1" label="$2" desc="$3"
  shift 3
  _TB_ICONS+=("${icon:-  }")
  _TB_LABELS+=("$label")
  _TB_DESCS+=("$desc")
  _TB_CMDS+=("$(printf '%q ' "$@")")
}

# toolbox_plugin <name>... — source <name>.sh from the first directory of
# TOOLBOX_PLUGIN_PATH that has it. A plugin is plain bash that calls this
# API; each one is loaded once, so plugins can pull in the ones they need.
toolbox_plugin() {
  local _tb_name _tb_dir _tb_file _tb_path
  local _tb_dirs=()
  _tb_path="${TOOLBOX_PLUGIN_PATH:-${TOOLBOX_DIR}/toolbox.d:${XDG_CONFIG_HOME:-$HOME/.config}/toolbox/plugins}"
  IFS=':' read -r -a _tb_dirs <<< "$_tb_path"
  for _tb_name in "$@"; do
    [[ "$_TB_PLUGINS" == *" ${_tb_name} "* ]] && continue
    _tb_file=""
    for _tb_dir in ${_tb_dirs[@]+"${_tb_dirs[@]}"}; do
      [[ -n "$_tb_dir" && -f "${_tb_dir}/${_tb_name}.sh" ]] || continue
      _tb_file="${_tb_dir}/${_tb_name}.sh"
      break
    done
    if [[ -z "$_tb_file" ]]; then
      err "toolbox_plugin: '${_tb_name}' not found in ${_tb_path}"
      return 1
    fi
    _TB_PLUGINS="${_TB_PLUGINS}${_tb_name} "
    # shellcheck disable=SC1090
    source "$_tb_file" || return 1
  done
}

# toolbox_on_start <command> [args...] — run a command once, before the menu
# first opens (check a login, a VPN, a required program ...). A command that
# fails stops the toolbox.
toolbox_on_start() {
  (( $# >= 1 )) || { err "toolbox_on_start: usage: toolbox_on_start <command> [args...]"; return 2; }
  _TB_START_HOOKS+=("$(printf '%q ' "$@")")
}

# toolbox_side_panel <title> <list-command> <open-command> [label]
# A second list on the right half of the menu. <list-command> prints its
# lines; Tab or → runs <open-command>. The optional label is a dim line
# under the title (where the list comes from, say). The panel shows only
# while the list command prints something. One panel per toolbox.
toolbox_side_panel() {
  (( $# >= 3 )) || { err "toolbox_side_panel: usage: toolbox_side_panel <title> <list-command> <open-command> [label]"; return 2; }
  _TB_SIDE_TITLE="$1"
  _TB_SIDE_LIST="$2"
  _TB_SIDE_OPEN="$3"
  _TB_SIDE_LABEL="${4:-$1}"
}

# One menu row: "<n>  <icon>  <label padded to width>  <dim description>".
_tb_row() {   # _tb_row <n> <icon> <label> <description> <width> <color:0|1>
  local pad=$(( $5 - ${#3} )) spaces=""
  (( pad > 0 )) && spaces=$(printf '%*s' "$pad" "")
  if [[ "$6" == 1 ]]; then
    printf '%2d  %s  %s%s  \033[2m%s\033[0m' "$1" "$2" "$3" "$spaces" "$4"
  elif [[ -n "$4" ]]; then
    printf '%2d  %s  %s%s  %s' "$1" "$2" "$3" "$spaces" "$4"
  else
    printf '%2d  %s  %s' "$1" "$2" "$3"
  fi
}

# All rows, one per line; the last one is always Exit.
_tb_rows() {   # _tb_rows <color:0|1>
  local n=${#_TB_LABELS[@]} i w=4
  for (( i = 0; i < n; i++ )); do
    (( ${#_TB_LABELS[i]} > w )) && w=${#_TB_LABELS[i]}
  done
  for (( i = 0; i < n; i++ )); do
    _tb_row "$(( i + 1 ))" "${_TB_ICONS[i]}" "${_TB_LABELS[i]}" "${_TB_DESCS[i]}" "$w" "$1"
    printf '\n'
  done
  _tb_row "$(( n + 1 ))" "🚪" "Exit" "q / Esc" "$w" "$1"
  printf '\n'
}

_tb_side_lines() {
  [[ -n "$_TB_SIDE_LIST" ]] || return 0
  eval "$_TB_SIDE_LIST" 2>/dev/null
  return 0
}

# toolbox_list — print the menu instead of opening it (tests, a quick look)
toolbox_list() {
  _tb_rows 0
  local side
  side=$(_tb_side_lines)
  if [[ -n "$side" ]]; then
    printf 'Tab  %s  (%s)\n' "$_TB_SIDE_TITLE" "$(printf '%s' "$side" | tr '\n' ' ')"
  fi
}

# The menu itself: typing filters the rows, arrows scroll (wrapping), 1-9
# jump straight to a row. Dispatch goes by the row number, never by the text
# of a row. Returns 1 on Esc / q; otherwise _TB_SELECTED holds the index of
# the chosen item, __TB_EXIT__ or __TB_SIDE__.
_tb_show_menu() {
  _TB_SELECTED=""
  UI_TITLE="${TOOLBOX_TITLE:-${TOOLBOX_NAME} TOOLBOX}"
  [[ -z "${TOOLBOX_TITLE:-}" && "$TOOLBOX_NAME" == "TOOLBOX" ]] && UI_TITLE="TOOLBOX"
  _ui_resize
  _ui_opts
  flush_input

  local total=$(( ${#_TB_LABELS[@]} + 1 )) i
  local binds=(--bind=q:abort --cycle --ansi)
  for (( i = 1; i <= total && i <= 9; i++ )); do
    binds+=("--bind=$i:clear-query+pos($i)+accept")
  done

  # The key hint, in a long and a short wording: the short one is used when
  # the long one would be cut off (narrow terminal, or half of it taken by
  # the side panel).
  local jump="1-$(( total < 9 ? total : 9 ))" room=$(( TERM_COLS - 8 ))
  local hint="Type to filter · ↑/↓ scroll · Enter = select · ${jump} = jump"
  local hint_short="Type · ↑/↓ · Enter · ${jump}"
  if (( total == 1 )); then
    hint="This toolbox is empty — add items with toolbox_item (see README.md)"
    hint_short="Empty — add items with toolbox_item"
  fi

  # Side panel: the right half of the screen shows the second list, Tab / →
  # open it (become = fzf ends and prints the marker instead of a row).
  local side head="" body=""
  side=$(_tb_side_lines)
  if [[ -n "$side" ]]; then
    room=$(( TERM_COLS * 55 / 100 - 8 ))
    binds+=("--bind=right:become(echo __TB_SIDE__)" "--bind=tab:become(echo __TB_SIDE__)")
    head=$(mktemp "${TMPDIR:-/tmp}/toolbox-side-head.XXXXXX")
    body=$(mktemp "${TMPDIR:-/tmp}/toolbox-side-body.XXXXXX")
    # The head of the panel mirrors the left half line for line (logo, blank,
    # hint, prompt), so that the rule below it sits level with the rule under
    # the prompt and the list level with the rows. The title is drawn in the
    # logo font when the menu shows its logo and the title fits the panel,
    # as plain text otherwise; the label takes the line of the key hint.
    local side_label=""
    [[ "$_TB_SIDE_LABEL" != "$_TB_SIDE_TITLE" ]] && side_label="$_TB_SIDE_LABEL"
    if [[ -n "$(logo_lines)" ]]; then
      local side_logo side_first
      side_logo=$(render_logo_text "$_TB_SIDE_TITLE")
      side_first=$(printf '%s' "$side_logo" | head -1)
      if (( ${#side_first} <= TERM_COLS * 45 / 100 - 4 )); then
        printf '%s\n' "$side_logo" | sed $'s/^/\033[1;36m/;s/$/\033[0m/' > "$head"
      else
        printf '\n\n\n\n\n\033[1;36m  %s\033[0m\n' "$_TB_SIDE_TITLE" > "$head"
      fi
      printf '\n\033[2m  %s\033[0m\n\n' "$side_label" >> "$head"
    else
      printf '\033[1;36m  %s\033[0m  \033[2m%s\033[0m\n\n' "$_TB_SIDE_TITLE" "$side_label" > "$head"
    fi
    printf '%s\n' "$side" | sed 's/^/  /' > "$body"
    # Only fzf knows the panel width (FZF_PREVIEW_COLUMNS), so the rule is
    # drawn by the preview command itself.
    binds+=(--preview="cat '$head'; printf '\033[1;36m'; printf '─%.0s' \$(seq 1 \${FZF_PREVIEW_COLUMNS:-40}); printf '\033[0m\n'; cat '$body'")
    binds+=(--preview-window=right,45%,border-left)
    local side_name
    side_name=$(printf '%s' "$_TB_SIDE_TITLE" | tr '[:upper:]' '[:lower:]')
    hint="${hint} · Tab/→ = ${side_name}"
    hint_short="${hint_short} · Tab/→ = ${side_name}"
  fi
  hint="${hint} · Esc/q = exit"
  hint_short="${hint_short} · Esc/q"
  (( ${#hint} > room )) && hint="$hint_short"

  local selected rc
  selected=$(_tb_rows 1 | _ui_fzf "${UI_OPTS[@]}" \
    --prompt="  filter > " \
    --query="" \
    --header="$(_ui_header "$hint")" \
    --header-first \
    "${binds[@]}")
  rc=$?
  [[ -n "$head" ]] && rm -f "$head" "$body"
  (( rc == 0 )) || return 1

  if [[ "$selected" == "__TB_SIDE__" ]]; then
    _TB_SELECTED="__TB_SIDE__"
    return 0
  fi
  local num="${selected%%  *}"
  num="${num// /}"
  [[ "$num" =~ ^[0-9]+$ ]] || return 1
  if (( num == total )); then
    _TB_SELECTED="__TB_EXIT__"
  else
    _TB_SELECTED=$(( num - 1 ))
  fi
}

# toolbox_run — run the start hooks, then show the menu until Exit / Esc.
toolbox_run() {
  (( _TB_RAN )) && return 0
  _TB_RAN=1

  if [[ -n "${TOOLBOX_LIST:-}" ]]; then
    toolbox_list
    return 0
  fi
  if ! command -v fzf >/dev/null 2>&1; then
    err "fzf is not installed (the menu is drawn with it)."
    info "Install it: https://github.com/junegunn/fzf#installation"
    return 1
  fi

  local hook
  for hook in ${_TB_START_HOOKS[@]+"${_TB_START_HOOKS[@]}"}; do
    eval "$hook" || return $?
  done

  while true; do
    _tb_show_menu || break
    case "$_TB_SELECTED" in
      __TB_EXIT__) break ;;
      __TB_SIDE__) eval "$_TB_SIDE_OPEN" ;;
      *)           eval "${_TB_CMDS[_TB_SELECTED]}" ;;
    esac
  done
  echo ""
  ok "Bye!"
}

# ═══════════════════════════════════════════════════════════════════════
# Command mode: toolbox.sh [options] [Toolboxfile | directory]
# ═══════════════════════════════════════════════════════════════════════

_tb_usage() {
  cat << USAGE
cli-toolbox ${TOOLBOX_VERSION} — an empty toolbox for your terminal

Usage:
  toolbox.sh [options] [Toolboxfile | directory]

  Opens the menu described by ./Toolboxfile (or by the given file, or by the
  Toolboxfile in the given directory). With no Toolboxfile the menu is empty.

Options:
  -l, --list      print the menu instead of opening it
  -h, --help      this text
  -v, --version   the version

A Toolboxfile is plain bash:

  TOOLBOX_NAME="ACME"
  toolbox_item "📦" "Disk usage" "df -h" paused df -h

See README.md for the rest: plugins, start hooks, the side panel, panels.
USAGE
}

if (( ! _TB_SOURCED )); then
  _TB_FILE=""
  while (( $# > 0 )); do
    case "$1" in
      -h|--help)    _tb_usage; exit 0 ;;
      -v|--version) echo "cli-toolbox ${TOOLBOX_VERSION}"; exit 0 ;;
      -l|--list)    TOOLBOX_LIST=1 ;;
      -*)           err "unknown option: $1"; _tb_usage >&2; exit 2 ;;
      *)            _TB_FILE="$1" ;;
    esac
    shift
  done
  if [[ -n "$_TB_FILE" ]]; then
    [[ -d "$_TB_FILE" ]] && _TB_FILE="${_TB_FILE%/}/Toolboxfile"
    [[ -f "$_TB_FILE" ]] || { err "no such Toolboxfile: ${_TB_FILE}"; exit 1; }
  elif [[ -f "./Toolboxfile" ]]; then
    _TB_FILE="./Toolboxfile"
  fi
  if [[ -n "$_TB_FILE" ]]; then
    TOOLBOX_DIR="$(cd "$(dirname "$_TB_FILE")" && pwd)"
    # shellcheck disable=SC1090
    source "$_TB_FILE" || exit 1
  fi
  toolbox_run
  exit $?
fi
