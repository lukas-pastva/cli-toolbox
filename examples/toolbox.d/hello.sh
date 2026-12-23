# hello — an example plugin.
#
# A plugin is a bash file that calls the toolbox API. It is sourced by
# `toolbox_plugin hello` from inside a function, so set globals with plain
# assignments (NAME=value), not with `declare`.
#
# Configuration, if a plugin needs any, is just variables the Toolboxfile
# sets before loading it:
#
#     HELLO_NAME="world"
#     toolbox_plugin hello

: "${HELLO_NAME:=${USER:-world}}"

hello_say() {
  section "Hello"
  sline "${GREEN}✔${NC}" "Hello, ${HELLO_NAME}!"
  sline "${CYAN}▸${NC}" "This screen was drawn by toolbox.d/hello.sh"
  pause_close
}

# Runs once, before the menu first opens. Returning non-zero would stop the
# toolbox — useful for "you are not logged in" kinds of checks.
hello_check() {
  command -v fzf >/dev/null 2>&1
}

toolbox_on_start hello_check
toolbox_item "👋" "Say hello" "to ${HELLO_NAME}" hello_say
