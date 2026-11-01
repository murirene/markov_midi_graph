#!/usr/bin/env bash
# The markov_midi_graph dev workspace in ONE Terminal window: a tmux session
# named "bloom" with five color-coded, titled panes (same parts as
# rene_full_moon_bloom_startup.sh). Panes resize with the window, and
# everything keeps running when you detach (Ctrl-b d) or close Terminal.
#
# First run creates the session (starting PostgreSQL and the rene-hub page if
# they're down); later runs just reattach. The current Terminal window is
# resized to fill the widest display before attaching.
#
#   scripts/rene_full_moon_bloom_tmux.sh [--layout laptop|large]
#                                        [--palette bloom|classic]
#                                        [--no-attach] [--kill]
#
#   --layout     only used when the session is created (default: from displays)
#   --palette    bloom (default) or classic; only used when created
#   --no-attach  create the session but stay where you are
#   --kill       end the session and everything running in it
set -euo pipefail

source "$(dirname "$0")/bloom_common.sh"
SESSION=bloom

layout=""
palette=bloom
attach=1
while [[ $# -gt 0 ]]; do
  case "$1" in
    --layout) layout="${2:-}"; shift 2 ;;
    --palette) palette="${2:-}"; shift 2 ;;
    --no-attach) attach=0; shift ;;
    --kill)
      tmux kill-session -t "$SESSION" 2>/dev/null && echo "session $SESSION ended" || echo "no session $SESSION"
      exit 0 ;;
    -h|--help) sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $1 (try --help)" >&2; exit 2 ;;
  esac
done

command -v tmux >/dev/null || { echo "tmux is not installed: brew install tmux" >&2; exit 1; }
check_palette "$palette"
pick_screen
[[ -n "$layout" ]] || layout="$(default_layout)"

# style PANE_ID KEY TITLE: pane title shown in its top border, colors from the palette.
style() {
  local bg fg cursor
  read -r bg fg cursor <<<"$(palette_colors "$palette" "$2")"
  tmux select-pane -t "$1" -T "$3"
  # A pane option, not `select-pane -P`: that expands formats, and a color
  # like #FCE8F6 would turn into "*CE8F6" (#F is the window-flags format).
  tmux set -p -t "$1" window-style "bg=#$bg,fg=#$fg"
}

# split TARGET -h|-v PERCENT DIR: new pane taking PERCENT of TARGET; prints its id.
split() {
  tmux split-window -t "$1" "$2" -l "$3%" -c "$4" -P -F '#{pane_id}'
}

create_session() {
  ensure_postgres
  ensure_hub

  # Start detached at roughly the final size (SF Mono 11: ~7x15 points per
  # cell) so the percentage splits come out close before attaching.
  tmux new-session -d -s "$SESSION" -n dev -c "$PROJECT_DIR" \
    -x $(( sw / 7 )) -y $(( sh / 15 ))
  local editor db ui shell api
  editor="$(tmux display-message -p -t "$SESSION:dev" '#{pane_id}')"

  case "$layout" in
    laptop)
      # Editor left 58%; right column 19/19/29/33 like the window layout.
      db="$(split "$editor" -h 42 "$SERVER_DIR")"
      ui="$(split "$db" -v 81 "$PROJECT_DIR")"
      shell="$(split "$ui" -v 77 "$PROJECT_DIR")"
      api="$(split "$shell" -v 53 "$SERVER_DIR")"
      ;;
    large)
      # Editor left half; servers on top (room for logs), DB and shell below.
      api="$(split "$editor" -h 50 "$SERVER_DIR")"
      db="$(split "$api" -v 40 "$SERVER_DIR")"
      ui="$(split "$api" -h 50 "$PROJECT_DIR")"
      shell="$(split "$db" -h 50 "$PROJECT_DIR")"
      ;;
    *) echo "unknown layout: $layout (laptop|large)" >&2; tmux kill-session -t "$SESSION"; exit 2 ;;
  esac

  style "$editor" editor "NeoVim Editor"
  style "$db" db "Database"
  style "$ui" ui "UI Server"
  style "$shell" shell "Typescript"
  style "$api" api "Node JS"

  # Session look and feel. Mouse on: click to focus, drag borders, scroll.
  tmux set -t "$SESSION" mouse on
  tmux set -t "$SESSION" focus-events on
  tmux set -t "$SESSION" status-style "bg=#16161A,fg=#E8E8E8"
  tmux set -t "$SESSION" status-left " bloom "
  tmux set -t "$SESSION" status-right " Ctrl-b z zoom · Ctrl-b d detach · localhost:4300/rene "
  tmux set -t "$SESSION" status-right-length 80
  tmux set -w -t "$SESSION:dev" pane-border-status top
  tmux set -w -t "$SESSION:dev" pane-border-format " #{pane_title} "
  tmux set -w -t "$SESSION:dev" pane-active-border-style "fg=#7C9CFF,bold"
  # Keep the titles above even when nvim or the shell try to rename panes.
  tmux set -w -t "$SESSION:dev" allow-set-title off 2>/dev/null || true
  # Without this, Esc in nvim waits ~0.5s inside tmux.
  tmux set -s escape-time 10

  # Commands are typed into a shell, so a crashed server leaves you at a prompt.
  tmux send-keys -t "$api" "npm run dev" Enter
  tmux send-keys -t "$ui" "npm run dev" Enter
  tmux send-keys -t "$db" "npm run db:psql-app" Enter
  tmux send-keys -t "$editor" "nvim ." Enter
  tmux select-pane -t "$editor"
  echo "created tmux session $SESSION  layout=$layout  palette=$palette"
}

tmux has-session -t "$SESSION" 2>/dev/null || create_session

(( attach )) || exit 0

if [[ -n "${TMUX:-}" ]]; then
  exec tmux switch-client -t "$SESSION"
fi

# Fill the widest display with this Terminal window, then attach.
if [[ "${TERM_PROGRAM:-}" == "Apple_Terminal" ]]; then
  osascript -e "tell application \"Terminal\" to set bounds of front window to {$sx, $sy, $(( sx + sw )), $(( sy + sh ))}" || true
fi
exec tmux attach -t "$SESSION"
