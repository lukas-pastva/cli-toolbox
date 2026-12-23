# cli-toolbox

An empty toolbox for your terminal: a full-screen menu under a big ASCII
logo, with nothing in it until you put your own tools there.

```
╭─ ACME TOOLBOX ───────────────────────────────────────────────────────────────╮
│      █████╗  ██████╗███╗   ███╗███████╗                                      │
│     ██╔══██╗██╔════╝████╗ ████║██╔════╝                                      │
│     ███████║██║     ██╔████╔██║█████╗                                        │
│     ██╔══██║██║     ██║╚██╔╝██║██╔══╝                                        │
│     ██║  ██║╚██████╗██║ ╚═╝ ██║███████╗                                      │
│     ╚═╝  ╚═╝ ╚═════╝╚═╝     ╚═╝╚══════╝                                      │
│                                                                              │
│     Type to filter · ↑/↓ scroll · Enter = select · 1-4 = jump · Esc/q = exit │
│   filter >                                                                   │
│ ──────────────────────────────────────────────────────────────────────────── │
│ ▌  1  📦  Disk usage  df -h                                                  │
│    2  📅  Calendar    this month                                             │
│    3  📝  Notes       edit notes.txt in $EDITOR                              │
│    4  🚪  Exit        q / Esc                                                │
╰──────────────────────────────────────────────────────────────────────────────╯
```

## Why it is empty

What belongs in such a menu is different for every team and every employer.
One works with Kubernetes, another does not; one tracks work in a ticket
system, another forbids AI assistants altogether. A menu that ships with
"features" is wrong for most of them.

So this project is only the frame: the logo, the menu, the panels, and a
small API to fill them. **Everything the menu can do lives in files of your
own**, which stay on your machine and never have to be published — neither
the tools nor the list of things you work with.

## Requirements

- bash 3.2 or newer (the stock macOS bash works)
- [fzf](https://github.com/junegunn/fzf) 0.38 or newer

## Install

It is one file. Clone the repository, or just download `toolbox.sh`:

```bash
git clone https://github.com/lukas-pastva/cli-toolbox.git
```

## Quick start

Put a file called `Toolboxfile` in a directory:

```bash
TOOLBOX_NAME="ACME"

toolbox_item "📦" "Disk usage" "df -h"      paused df -h
toolbox_item "📅" "Calendar"   "this month" paused cal
toolbox_item "📝" "Notes"      "edit notes.txt in \$EDITOR" edit_notes

edit_notes() { "${EDITOR:-vi}" "${TOOLBOX_DIR}/notes.txt"; }
```

and open it:

```bash
/path/to/cli-toolbox/toolbox.sh          # uses ./Toolboxfile
/path/to/cli-toolbox/toolbox.sh ~/work   # uses ~/work/Toolboxfile
```

A Toolboxfile is plain bash, so an item can run anything: a function
defined next to it, a script, a one-liner. There is a fuller example in
[`examples/`](examples/):

```bash
./toolbox.sh examples
```

With no Toolboxfile you get the menu with the single item every toolbox
has: Exit.

### As a library

If you would rather have an executable of your own (`./toolbox.sh` in each
project, say), source the engine and call `toolbox_run` at the end:

```bash
#!/usr/bin/env bash
source /path/to/cli-toolbox/toolbox.sh

TOOLBOX_NAME="ACME"
toolbox_item "📦" "Disk usage" "df -h" paused df -h
toolbox_run
```

## Keys

| Key              | What it does                                   |
| ---------------- | ---------------------------------------------- |
| typing           | filters the rows (fuzzy)                       |
| `↑` / `↓`        | move, wrapping around                          |
| `Enter`          | run the selected row                           |
| `1` … `9`        | run that row straight away                     |
| `Tab` / `→`      | open the side panel, if the toolbox has one    |
| `Esc` / `q`      | exit (inside a panel: go back)                 |

## API

Everything below is available in a Toolboxfile, in a plugin, and after
`source toolbox.sh`.

### Building the menu

| Function | |
| --- | --- |
| `toolbox_item <icon> <label> <description> <command> [args...]` | Add a row. Choosing it runs the command in the toolbox's own shell, then the menu comes back. Rows appear in the order they were added; Exit is always last. |
| `toolbox_plugin <name>...` | Load `<name>.sh` from the plugin path. Each plugin is loaded once. |
| `toolbox_on_start <command> [args...]` | Run a command once before the menu first opens. If it fails, the toolbox stops — the place for "are you logged in?" checks. |
| `toolbox_side_panel <title> <list-command> <open-command> [label]` | A second list on the right half of the menu. `list-command` prints its lines, `Tab` / `→` runs `open-command`. Shown only while the list is not empty. |
| `toolbox_run` | Library mode only: open the menu. Returns when the user exits. |

Use a "wide" emoji without a variation selector as the icon (📦 rather
than ⚙️) to keep the columns straight.

### Settings

Plain variables, set anywhere before the menu opens:

| Variable | Default | |
| --- | --- | --- |
| `TOOLBOX_NAME` | `TOOLBOX` | The logo and the panel title. Letters, digits, `_`, `-`, `.` and spaces have glyphs. |
| `TOOLBOX_TITLE` | `<NAME> TOOLBOX` | The panel title, if you want another one. |
| `TOOLBOX_LOGO` | built from the name | Your own logo: six lines of text. |
| `TOOLBOX_PLUGIN_PATH` | `<TOOLBOX_DIR>/toolbox.d:~/.config/toolbox/plugins` | Colon-separated directories searched by `toolbox_plugin`. |
| `TOOLBOX_LIST` | | Non-empty: print the menu instead of opening it (same as `--list`). |

And two that the engine sets for you:

| Variable | |
| --- | --- |
| `TOOLBOX_DIR` | The directory the toolbox belongs to: where the Toolboxfile is, or where your own script is. |
| `TOOLBOX_RUNNING` | Exported as `1` while a toolbox runs — see [Opening it automatically](#opening-it-automatically). |

### Screens for your own tools

The menu is full-screen, so the output of a quick command would vanish the
moment it is printed. These helpers keep your tools inside the same frame:

| Function | |
| --- | --- |
| `paused <command> [args...]` | Run a command, then wait for a key. |
| `pause` | Wait for a key. |
| `confirm "Question?"` | Ask y/N; true on yes. |
| `info` / `ok` / `warn` / `err` `"text"` | One-line messages with a coloured marker. |
| `section "Title"` | Clear the screen and open a frame with the logo and a title. |
| `sline "<icon>" "text"` | A line inside the frame. |
| `sblank` | An empty line inside the frame. |
| `section_close` | Close the frame (it always fills the terminal). |
| `pause_close` | Close the frame and wait for a key. |
| `ui_select "<lines>" "<prompt>" "<header>"` | A full-screen picker. The chosen line comes back in `UI_RESULT`; `Esc` returns 1. Set `UI_TITLE` for the border label and `UI_EXTRA_OPTS=(...)` to pass extra fzf options (a preview, a key binding) to one picker. |
| `ui_input "<prompt>" "<header>" [prefill]` | A full-screen text prompt. The text comes back in `UI_RESULT`; `Esc` returns 1. |
| `render_logo_text "<text>"` | Any text in the logo font. |
| `short_path <path>` | The path with your home directory written as `~`. |

Colours for `sline` icons and your own output: `RED`, `GREEN`, `YELLOW`,
`CYAN`, `BOLD`, `DIM`, `NC` (reset).

```bash
pick_and_show() {
  UI_TITLE="ACME  logs"
  ui_select "$(ls /var/log)" "log" "Enter = open · Esc = back" || return 0
  less "/var/log/${UI_RESULT}"
}

status_screen() {
  section "Status"
  sline "${GREEN}✔${NC}" "Disk: $(df -h / | awk 'NR==2 {print $5}') used"
  sline "${YELLOW}⚠${NC}" "Uptime: $(uptime | sed 's/.*up //; s/,.*//')"
  pause_close
}
```

## Plugins

A plugin is a bash file that calls the same API — a reusable piece of a
menu kept in its own file:

```bash
# ~/.config/toolbox/plugins/notes.sh
: "${NOTES_FILE:=${TOOLBOX_DIR}/notes.txt}"

notes_edit() { "${EDITOR:-vi}" "$NOTES_FILE"; }

toolbox_item "📝" "Notes" "$(short_path "$NOTES_FILE")" notes_edit
```

```bash
# Toolboxfile
NOTES_FILE="$HOME/work/notes.md"     # plugins are configured with variables
toolbox_plugin notes
```

`toolbox_plugin` looks in `<TOOLBOX_DIR>/toolbox.d/` first, then in
`~/.config/toolbox/plugins/`; set `TOOLBOX_PLUGIN_PATH` to look elsewhere.
That gives you per-project plugins and a private shared set, and lets each
project pick only the ones that make sense there.

Three things to know when writing one:

- A plugin is sourced from inside a function. Set globals with plain
  assignments (`NAME=value`, `LIST=(a b)`), not with `declare`.
- A plugin can depend on another one: call `toolbox_plugin other` at its
  top. Loading the same plugin twice is a no-op.
- Rows are added in loading order, so the order of `toolbox_item` and
  `toolbox_plugin` lines in the Toolboxfile is the order of the menu.

## Opening it automatically

While a toolbox runs, `TOOLBOX_RUNNING=1` is exported to everything it
starts. That makes it safe to open a toolbox from a directory hook — the
shells the toolbox itself opens will not open it again. With
[direnv](https://direnv.net), in the project's `.envrc`:

```bash
if [[ "${TOOLBOX_RUNNING:-}" != "1" ]]; then
  ./toolbox.sh
fi
```

## Tests

```bash
bash test/smoke.sh          # the bash on your PATH
/bin/bash test/smoke.sh     # e.g. the bash 3.2 that macOS ships
```

## License

[MIT](LICENSE)
