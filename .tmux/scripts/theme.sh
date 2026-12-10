#!/usr/bin/env bash
# Live theme primary/background color switcher that also persists to ~/.tmux.conf.
set -euo pipefail

TMUX_CONF="$HOME/.tmux.conf"
SELF="$HOME/.tmux/scripts/theme.sh"

msg() {
  tmux display-message "$1"
}

validate_hex() {
  local hex="$1"
  if [[ ! "$hex" =~ ^#[0-9a-fA-F]{6}$ ]]; then
    msg "Invalid hex color '$hex' (use format #RRGGBB)"
    exit 1
  fi
}

persist_option() {
  local opt="$1"
  local val="$2"
  [[ -w "$TMUX_CONF" ]] || return 0
  python3 - "$TMUX_CONF" "$opt" "$val" <<'PY'
import re, sys
conf_path, opt, val = sys.argv[1], sys.argv[2], sys.argv[3]
with open(conf_path, "r", encoding="utf-8") as f:
    text = f.read()
pattern = re.compile(rf'^(set(?:-option)?\s+-g\s+{re.escape(opt)}\s+)"[^"]*"', re.MULTILINE)
new_text, count = pattern.subn(rf'\1"{val}"', text, count=1)
if count:
    with open(conf_path, "w", encoding="utf-8") as f:
        f.write(new_text)
PY
}

set_primary() {
  local hex="$1"
  validate_hex "$hex"
  local bg
  bg="$(tmux show-option -gqv @bg_color || true)"
  [[ -z "$bg" ]] && bg="#1e1e2e"

  tmux set-option -g @primary_color "$hex"
  tmux set-option -g status-style "bg=$hex,fg=$bg"
  tmux set-option -g pane-active-border-style "fg=$hex"
  tmux set-option -g display-panes-active-colour "$hex"
  persist_option "@primary_color" "$hex"
  msg "Primary color set to $hex"
}

set_bg() {
  local hex="$1"
  validate_hex "$hex"
  local primary
  primary="$(tmux show-option -gqv @primary_color || true)"
  [[ -z "$primary" ]] && primary="#abe8b3"

  tmux set-option -g @bg_color "$hex"
  tmux set-option -g window-style "bg=$hex,fg=#cdd6f4"
  tmux set-option -g window-active-style "bg=$hex,fg=#cdd6f4"
  tmux set-option -g status-style "bg=$primary,fg=$hex"
  persist_option "@bg_color" "$hex"
  msg "Background color set to $hex"
}

show_menu() {
  local client_tty="${1:-}"
  local cur_primary cur_bg
  cur_primary="$(tmux show-option -gqv @primary_color || true)"
  cur_bg="$(tmux show-option -gqv @bg_color || true)"
  [[ -z "$cur_primary" ]] && cur_primary="#abe8b3"
  [[ -z "$cur_bg" ]] && cur_bg="#1e1e2e"

  local args=(-T "#[align=centre]Tmux Colors (Primary: $cur_primary)" -x C -y C)
  [[ -n "$client_tty" ]] && args=(-c "$client_tty" "${args[@]}")

  args+=(
    "Green (Default)  #abe8b3" g "run-shell -b \"$SELF set-primary '#abe8b3'\""
    "Blue             #89b4fa" b "run-shell -b \"$SELF set-primary '#89b4fa'\""
    "Mauve            #cba6f7" m "run-shell -b \"$SELF set-primary '#cba6f7'\""
    "Pink             #f265ad" p "run-shell -b \"$SELF set-primary '#f265ad'\""
    "Peach            #fab387" o "run-shell -b \"$SELF set-primary '#fab387'\""
    "Teal             #94e2d5" t "run-shell -b \"$SELF set-primary '#94e2d5'\""
    ""
    "Custom Primary Hex..." c "command-prompt -p 'Primary hex (#RRGGBB):' -I '$cur_primary' \"run-shell -b \\\"$SELF set-primary '%%'\\\"\""
    "Custom Background Hex ($cur_bg)..." B "command-prompt -p 'Background hex (#RRGGBB):' -I '$cur_bg' \"run-shell -b \\\"$SELF set-bg '%%'\\\"\""
  )

  tmux display-menu "${args[@]}"
}

cmd="${1:-menu}"
shift || true
case "$cmd" in
  menu) show_menu "${1:-}" ;;
  set-primary) set_primary "${1:-}" ;;
  set-bg) set_bg "${1:-}" ;;
  *)
    msg "Unknown theme command: $cmd"
    exit 1
    ;;
esac
