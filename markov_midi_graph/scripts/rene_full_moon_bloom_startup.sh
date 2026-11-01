#!/usr/bin/env bash
# Opens the markov_midi_graph dev workspace as five color-coded Terminal windows
# in the current Space:
#
#   NeoVim Editor  nvim .                     (project root)
#   Database       npm run db:psql-app        (server/)
#   UI Server      npm run dev  -> Vite       (project root)
#   Typescript     plain zsh for git/tsc      (project root)
#   Node JS        npm run dev  -> Express    (server/)
#
# It picks a layout from the attached displays: "laptop" on the built-in screen
# alone, "large" when a display at least 1920 points wide is attached (the
# workspace goes on that display). PostgreSQL and the rene-hub page
# (http://localhost:4300/rene) are started first if they're down.
#
# Safe to run again: a window whose title already matches is only moved and
# recolored, its command is not started a second time. Use that to re-layout
# after plugging in or unplugging a monitor.
#
#   scripts/rene_full_moon_bloom_startup.sh [--layout laptop|large]
#                                           [--palette classic|bloom]
#                                           [--dry-run]
#
#   classic  the original saturated backgrounds (default on the laptop)
#   bloom    dark tinted backgrounds, higher contrast (default on a large display)
#
# See also rene_full_moon_bloom_tmux.sh: the same workspace in one window.
set -euo pipefail

source "$(dirname "$0")/bloom_common.sh"
GAP=6

layout=""
palette=""
dry_run=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --layout) layout="${2:-}"; shift 2 ;;
    --palette) palette="${2:-}"; shift 2 ;;
    --dry-run) dry_run=1; shift ;;
    -h|--help) sed -n '2,27p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $1 (try --help)" >&2; exit 2 ;;
  esac
done

pick_screen
[[ -n "$layout" ]] || layout="$(default_layout)"
if [[ -z "$palette" ]]; then
  if [[ "$layout" == large ]]; then palette=bloom; else palette=classic; fi
fi
check_palette "$palette"

# --- Geometry ----------------------------------------------------------------
# box NAME LEFT TOP WIDTH HEIGHT  (fractions of the chosen screen)
# Sets BOUNDS_<NAME> to "left,top,right,bottom" in pixels, with a small gap
# between windows.
box() {
  local name="$1" fl="$2" ft="$3" fw="$4" fh="$5"
  printf -v "BOUNDS_$name" "%s" "$(awk -v x="$sx" -v y="$sy" -v w="$sw" -v h="$sh" -v g="$GAP" \
    -v fl="$fl" -v ft="$ft" -v fw="$fw" -v fh="$fh" 'BEGIN {
      printf "%d,%d,%d,%d", x + w*fl + g, y + h*ft + g,
                            x + w*(fl+fw) - g, y + h*(ft+fh) - g }')"
}

case "$layout" in
  laptop)
    # Editor on the left, the four helpers stacked on the right.
    box editor 0    0    0.58 1
    box db     0.58 0    0.42 0.19
    box ui     0.58 0.19 0.42 0.19
    box shell  0.58 0.38 0.42 0.29
    box api    0.58 0.67 0.42 0.33
    ;;
  large)
    # Editor on the left half; servers on top (room for logs), DB and shell below.
    box editor 0    0    0.5  1
    box api    0.5  0    0.25 0.6
    box ui     0.75 0    0.25 0.6
    box db     0.5  0.6  0.25 0.4
    box shell  0.75 0.6  0.25 0.4
    ;;
  *) echo "unknown layout: $layout (laptop|large)" >&2; exit 2 ;;
esac

rgb16() { printf "%d,%d,%d" $((16#${1:0:2} * 257)) $((16#${1:2:2} * 257)) $((16#${1:4:2} * 257)); }

# --- Panes -------------------------------------------------------------------
# key | window title | working dir | command ("" = just a shell)
PANES=(
  "api|Node JS|$SERVER_DIR|npm run dev"
  "ui|UI Server|$PROJECT_DIR|npm run dev"
  "db|Database|$SERVER_DIR|npm run db:psql-app"
  "shell|Typescript|$PROJECT_DIR|"
  "editor|NeoVim Editor|$PROJECT_DIR|nvim ."
)

echo "screen ${sw}x${sh} at ${sx},${sy}  layout=$layout  palette=$palette"

ensure_postgres "$dry_run"
ensure_hub "$dry_run"

# ensure_window TITLE DIR COMMAND BOUNDS BG FG CURSOR
# Reuses the window whose tab has TITLE, otherwise opens one and runs COMMAND.
ensure_window() {
  osascript - "$@" <<'APPLESCRIPT'
on toList(csv)
  set AppleScript's text item delimiters to ","
  set parts to text items of csv
  set AppleScript's text item delimiters to ""
  set nums to {}
  repeat with p in parts
    set end of nums to (p as integer)
  end repeat
  return nums
end toList

on run argv
  set {winTitle, workDir, cmd, boundsCsv, bgCsv, fgCsv, cursorCsv} to argv
  tell application "Terminal"
    set t to missing value
    repeat with w in windows
      -- Some windows (Settings, ones mid-close) have no tab; skip them.
      try
        if custom title of selected tab of w is winTitle then
          set t to selected tab of w
          set targetWindow to w
          exit repeat
        end if
      end try
    end repeat

    if t is missing value then
      set shellLine to "cd " & quoted form of workDir
      if cmd is not "" then set shellLine to shellLine & " && " & cmd
      set t to do script shellLine
      set targetWindow to window 1
      set result_ to "opened"
    else
      set result_ to "reused"
    end if

    set current settings of t to settings set "Basic"
    set custom title of t to winTitle
    set title displays custom title of t to true
    set background color of t to my toList(bgCsv)
    set normal text color of t to my toList(fgCsv)
    set bold text color of t to my toList(fgCsv)
    set cursor color of t to my toList(cursorCsv)
    set bounds of targetWindow to my toList(boundsCsv)
  end tell
  return result_
end run
APPLESCRIPT
}

for pane in "${PANES[@]}"; do
  IFS="|" read -r key title dir cmd <<<"$pane"
  read -r bg fg cursor <<<"$(palette_colors "$palette" "$key")"
  bounds_var="BOUNDS_$key"
  if (( dry_run )); then
    printf "%-14s bounds=%-20s bg=#%s  %s\n" "$title" "${!bounds_var}" "$bg" "${cmd:-(shell)}"
    continue
  fi
  status="$(ensure_window "$title" "$dir" "$cmd" "${!bounds_var}" \
    "$(rgb16 "$bg")" "$(rgb16 "$fg")" "$(rgb16 "$cursor")")"
  printf "%-14s %s\n" "$title" "$status"
done

(( dry_run )) || osascript -e 'tell application "Terminal" to activate'
