#!/usr/bin/env bash
# Manage 1-5 saved tmux session+panel slots using tmux-resurrect.
set -euo pipefail

SLOTS_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/tmux/slots"
RESURRECT_DIR="$HOME/.tmux/plugins/tmux-resurrect"
RESURRECT_SAVE="$RESURRECT_DIR/scripts/save.sh"
RESURRECT_RESTORE="$RESURRECT_DIR/scripts/restore.sh"
SELF="$HOME/.tmux/scripts/session-slots.sh"

msg() {
  tmux display-message "$1"
}

validate_slot() {
  local slot="${1:-}"
  if [[ ! "$slot" =~ ^[1-5]$ ]]; then
    msg "Invalid slot '$slot' (must be 1-5)"
    exit 1
  fi
}

slot_dir() {
  echo "$SLOTS_DIR/slot-$1"
}

slot_label() {
  local slot="$1"
  local dir
  dir="$(slot_dir "$slot")"
  if [[ -f "$dir/meta" && -f "$dir/last" ]]; then
    local session="" windows="" panes="" saved=""
    while IFS='=' read -r k v; do
      case "$k" in
        session) session="$v" ;;
        windows) windows="$v" ;;
        panes) panes="$v" ;;
        saved) saved="$v" ;;
      esac
    done < "$dir/meta"
    echo "[$slot] ${session:-session} (${windows:-?} panels, ${panes:-?} panes) ${saved}"
  else
    echo "[$slot] (empty)"
  fi
}

get_saved_session() {
  local dir="$1"
  local session=""
  if [[ -f "$dir/meta" ]]; then
    session="$(awk -F= '$1=="session"{print $2; exit}' "$dir/meta")"
  fi
  if [[ -z "$session" && -f "$dir/last" ]]; then
    session="$(awk -F'\t' '$1=="state"{print $2; exit}' "$dir/last")"
  fi
  echo "$session"
}

save_slot() {
  local slot="$1"
  local target_session="${2:-}"
  validate_slot "$slot"

  if [[ ! -x "$RESURRECT_SAVE" ]]; then
    msg "tmux-resurrect not found at $RESURRECT_SAVE"
    exit 1
  fi

  local cur_session win_count pane_count dir prev_resurrect_dir
  if [[ -n "$target_session" ]]; then
    cur_session="$target_session"
  else
    cur_session="$(tmux display-message -p '#{session_name}')"
  fi
  win_count="$(tmux list-windows -t "=$cur_session" | wc -l | tr -d ' ')"
  pane_count="$(tmux list-panes -s -t "=$cur_session" | wc -l | tr -d ' ')"

  dir="$(slot_dir "$slot")"
  mkdir -p "$dir"

  prev_resurrect_dir="$(tmux show-option -gqv @resurrect-dir || true)"
  tmux set-option -g @resurrect-dir "$dir"
  "$RESURRECT_SAVE" quiet >/dev/null 2>&1 || "$RESURRECT_SAVE" quiet

  if [[ -n "$prev_resurrect_dir" ]]; then
    tmux set-option -g @resurrect-dir "$prev_resurrect_dir"
  else
    tmux set-option -gu @resurrect-dir || true
  fi

  local last_target
  last_target="$(readlink -f "$dir/last" 2>/dev/null || true)"
  if [[ -z "$last_target" || ! -f "$last_target" ]]; then
    msg "Failed to save Slot $slot"
    exit 1
  fi

  # Filter snapshot so this slot stores only the active session and its panels/panes.
  python3 - "$last_target" "$cur_session" <<'PY'
import sys
path, target = sys.argv[1], sys.argv[2]
with open(path, "r", encoding="utf-8", errors="replace") as f:
    lines = f.readlines()
out = []
for line in lines:
    parts = line.rstrip("\n").split("\t")
    kind = parts[0] if parts else ""
    if kind in ("pane", "window", "grouped_session"):
        if len(parts) > 1 and parts[1] == target:
            out.append(line)
    elif kind == "state":
        continue
    else:
        out.append(line)
out.append(f"state\t{target}\t{target}\n")
with open(path, "w", encoding="utf-8") as f:
    f.writelines(out)
PY

  # Keep only the latest resurrect file and archive inside this slot.
  local keep_base
  keep_base="$(basename "$last_target")"
  find "$dir" -maxdepth 1 -type f -name 'tmux_resurrect_*.txt' ! -name "$keep_base" -delete

  cat > "$dir/meta" <<EOF
session=$cur_session
windows=$win_count
panes=$pane_count
saved=$(date '+%Y-%m-%d %H:%M')
EOF

  msg "Saved '$cur_session' (${win_count} panels, ${pane_count} panes) -> Slot $slot"
}

run_restore_dir() {
  local dir="$1"
  local prev_resurrect_dir
  prev_resurrect_dir="$(tmux show-option -gqv @resurrect-dir || true)"
  tmux set-option -g @resurrect-dir "$dir"
  "$RESURRECT_RESTORE" >/dev/null 2>&1 || "$RESURRECT_RESTORE"
  if [[ -n "$prev_resurrect_dir" ]]; then
    tmux set-option -g @resurrect-dir "$prev_resurrect_dir"
  else
    tmux set-option -gu @resurrect-dir || true
  fi
}

continue_slot() {
  local slot="$1"
  local client_tty="${2:-}"
  validate_slot "$slot"

  local dir saved_session
  dir="$(slot_dir "$slot")"
  if [[ ! -f "$dir/last" ]]; then
    msg "Slot $slot is empty"
    exit 0
  fi

  saved_session="$(get_saved_session "$dir")"
  if [[ -z "$saved_session" ]]; then
    msg "Slot $slot metadata is missing"
    exit 1
  fi

  local client_args=()
  [[ -n "$client_tty" ]] && client_args=(-c "$client_tty")

  if tmux has-session -t "=$saved_session" 2>/dev/null; then
    local cur_session
    cur_session="$(tmux display-message -p '#{session_name}')"
    if [[ "$cur_session" == "$saved_session" ]]; then
      msg "Already in '$saved_session' (use Reload in Ctrl+a S to revert)"
    else
      tmux switch-client "${client_args[@]}" -t "=$saved_session" 2>/dev/null || true
      msg "Continued '$saved_session' (Slot $slot)"
    fi
  else
    run_restore_dir "$dir"
    if tmux has-session -t "=$saved_session" 2>/dev/null; then
      tmux switch-client "${client_args[@]}" -t "=$saved_session" 2>/dev/null || true
    fi
    msg "Restored '$saved_session' from Slot $slot"
  fi
}

reload_slot() {
  local slot="$1"
  local client_tty="${2:-}"
  validate_slot "$slot"

  local dir saved_session
  dir="$(slot_dir "$slot")"
  if [[ ! -f "$dir/last" ]]; then
    msg "Slot $slot is empty"
    exit 0
  fi

  saved_session="$(get_saved_session "$dir")"
  if [[ -z "$saved_session" ]]; then
    msg "Slot $slot metadata is missing"
    exit 1
  fi

  local client_args=()
  [[ -n "$client_tty" ]] && client_args=(-c "$client_tty")

  local tmp_session=""
  if tmux has-session -t "=$saved_session" 2>/dev/null; then
    local session_count
    session_count="$(tmux list-sessions | wc -l | tr -d ' ')"
    if [[ "$session_count" -le 1 ]]; then
      tmp_session="_slot_restore_tmp_$$"
      tmux new-session -d -s "$tmp_session"
      tmux switch-client "${client_args[@]}" -t "=$tmp_session" 2>/dev/null || true
    fi
    tmux kill-session -t "=$saved_session"
  fi

  run_restore_dir "$dir"
  if tmux has-session -t "=$saved_session" 2>/dev/null; then
    tmux switch-client "${client_args[@]}" -t "=$saved_session" 2>/dev/null || true
  fi
  if [[ -n "$tmp_session" ]] && tmux has-session -t "=$tmp_session" 2>/dev/null; then
    tmux kill-session -t "=$tmp_session"
  fi
  msg "Reloaded '$saved_session' from Slot $slot"
}

delete_slot() {
  local slot="$1"
  validate_slot "$slot"
  rm -rf "$(slot_dir "$slot")"
  msg "Cleared Slot $slot"
}

show_main_menu() {
  local client_tty="${1:-}"
  local args=(-T "#[align=centre]Saved Sessions (Max 5)" -x C -y C)
  [[ -n "$client_tty" ]] && args=(-c "$client_tty" "${args[@]}")

  local i label dir
  for i in 1 2 3 4 5; do
    dir="$(slot_dir "$i")"
    label="$(slot_label "$i")"
    if [[ -f "$dir/last" ]]; then
      args+=("Continue $label" "$i" "run-shell -b \"$SELF continue $i '#{client_tty}'\"")
    else
      args+=("-Continue $label" "$i" "")
    fi
  done

  args+=("" \
    "Save current session -> Slot (1-5)..." "s" "run-shell -b \"$SELF save-menu '#{client_tty}'\"" \
    "Reload slot from disk (revert)..." "L" "run-shell -b \"$SELF reload-menu '#{client_tty}'\"" \
    "Delete saved slot..." "d" "run-shell -b \"$SELF delete-menu '#{client_tty}'\"" \
    "" \
    "Save ALL sessions (resurrect)" "a" "run-shell -b \"$RESURRECT_SAVE\"" \
    "Restore last ALL-sessions snapshot" "r" "run-shell -b \"$RESURRECT_RESTORE\"")

  tmux display-menu "${args[@]}"
}

show_slot_action_menu() {
  local action="$1"
  local title="$2"
  local client_tty="${3:-}"
  local args=(-T "#[align=centre]$title" -x C -y C)
  [[ -n "$client_tty" ]] && args=(-c "$client_tty" "${args[@]}")

  local i label dir
  for i in 1 2 3 4 5; do
    dir="$(slot_dir "$i")"
    label="$(slot_label "$i")"
    if [[ "$action" == "save" ]]; then
      args+=("Save -> $label" "$i" "run-shell -b \"$SELF save $i '#{session_name}'\"")
    elif [[ -f "$dir/last" ]]; then
      args+=("$label" "$i" "run-shell -b \"$SELF $action $i '#{client_tty}'\"")
    else
      args+=("-$label" "$i" "")
    fi
  done

  tmux display-menu "${args[@]}"
}

cmd="${1:-menu}"
shift || true
case "$cmd" in
  menu) show_main_menu "${1:-}" ;;
  save-menu) show_slot_action_menu "save" "Save Current Session to Slot (1-5)" "${1:-}" ;;
  reload-menu) show_slot_action_menu "reload" "Reload Slot from Disk (Revert)" "${1:-}" ;;
  delete-menu) show_slot_action_menu "delete" "Delete Saved Slot (1-5)" "${1:-}" ;;
  save) save_slot "${1:-}" "${2:-}" ;;
  continue) continue_slot "${1:-}" "${2:-}" ;;
  reload) reload_slot "${1:-}" "${2:-}" ;;
  delete) delete_slot "${1:-}" ;;
  *)
    msg "Unknown session-slots command: $cmd"
    exit 1
    ;;
esac
