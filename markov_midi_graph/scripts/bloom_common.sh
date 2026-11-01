# Shared by rene_full_moon_bloom_startup.sh (Terminal windows) and
# rene_full_moon_bloom_tmux.sh (one tmux session). Source it; don't run it.
# Written for macOS bash 3.2: no associative arrays.

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SERVER_DIR="$PROJECT_DIR/server"
HUB_DIR="$HOME/Desktop/awaiting_projects_CSE/rene-hub"
LARGE_MIN_WIDTH=1920

# pick_screen: sets sx sy sw sh to the visible area (menu bar and Dock
# excluded) of the widest display, in the top-left origin coordinates
# Terminal's window bounds use. Ties keep the primary display.
pick_screen() {
  local screens
  screens="$(osascript -l JavaScript -e '
    ObjC.import("AppKit")
    const all = $.NSScreen.screens
    const mainH = all.objectAtIndex(0).frame.size.height
    const out = []
    for (let i = 0; i < all.count; i++) {
      const f = all.objectAtIndex(i).visibleFrame
      out.push([f.origin.x, mainH - (f.origin.y + f.size.height),
                f.size.width, f.size.height].map(Math.round).join(" "))
    }
    out.join("\n")
  ')"
  read -r sx sy sw sh < <(sort -k3,3nr -s <<<"$screens" | head -n1)
}

# default_layout: "large" on a wide display, otherwise "laptop". Needs pick_screen.
default_layout() {
  if (( sw >= LARGE_MIN_WIDTH )); then echo large; else echo laptop; fi
}

# palette_colors PALETTE PANE: prints "background text cursor" as hex.
#   classic  the original saturated backgrounds
#   bloom    dark tints per role (Postgres blue, Vite magenta, Node amber,
#            your shell green); text above 13:1, red error text above 4.4:1
palette_colors() {
  case "$1:$2" in
    classic:editor) echo "171717 FFFFFF 8B8B8B" ;;
    classic:db)     echo "FC0207 FFFFFF 8B8B8B" ;;
    classic:ui)     echo "800002 FFFFFF 8B8B8B" ;;
    classic:shell)  echo "0001FF FFFFFF 8B8B8B" ;;
    classic:api)    echo "FD8008 FFFFFF 8B8B8B" ;;
    bloom:editor)   echo "16161A E8E8E8 9A9AA5" ;;
    bloom:db)       echo "0B2545 E6F0FF 5DA9FF" ;;
    bloom:ui)       echo "3B0F35 FCE8F6 E040B0" ;;
    bloom:shell)    echo "0F3320 E8FFF0 3DDC84" ;;
    bloom:api)      echo "3A2400 FFF4E0 FFB020" ;;
    *) return 1 ;;
  esac
}

check_palette() {
  palette_colors "$1" editor >/dev/null || { echo "unknown palette: $1 (classic|bloom)" >&2; exit 2; }
}

# The API and psql both need PostgreSQL; start it if it is down.
ensure_postgres() {
  local dry_run="${1:-0}"
  "$SERVER_DIR/scripts/db.sh" status >/dev/null 2>&1 && return 0
  if (( dry_run )); then
    echo "would start PostgreSQL (npm run db:start)"
  else
    echo "starting PostgreSQL..."
    "$SERVER_DIR/scripts/db.sh" start
  fi
}

# Start the rene-hub page (http://localhost:4300/rene) if it isn't running.
# A missing or failing hub never stops the dev workspace from opening.
ensure_hub() {
  local dry_run="${1:-0}"
  [[ -x "$HUB_DIR/hub.sh" ]] || return 0
  "$HUB_DIR/hub.sh" status >/dev/null 2>&1 && return 0
  if (( dry_run )); then
    echo "would start rene-hub (http://localhost:4300/rene)"
  else
    "$HUB_DIR/hub.sh" start || echo "rene-hub did not start; continuing" >&2
  fi
}
