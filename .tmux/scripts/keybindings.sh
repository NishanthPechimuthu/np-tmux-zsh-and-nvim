#!/usr/bin/env bash
# Interactive & persistent keybinding editor for ~/.tmux.conf.
set -euo pipefail

TMUX_CONF="$HOME/.tmux.conf"
SELF="$HOME/.tmux/scripts/keybindings.sh"

msg() {
  tmux display-message "$1"
}

get_bound_key() {
  local tag="$1"
  python3 - "$TMUX_CONF" "$tag" <<'PY'
import re, sys
conf_path, tag = sys.argv[1], sys.argv[2]
with open(conf_path, "r", encoding="utf-8") as f:
    for line in f:
        if f"# @bind:{tag}" in line:
            m = re.match(r'^\s*(?:set(?:-option)?\s+-g\s+prefix|bind(?:-key)?(?:\s+-r)?)\s+(\S+)', line)
            if m:
                print(m.group(1))
                break
PY
}

rebind_tag() {
  local tag="$1"
  local new_key="$2"
  if [[ -z "$new_key" || "$new_key" =~ [[:space:]] ]]; then
    msg "Invalid key '$new_key' (must be a single tmux key token like r, |, C-b)"
    exit 1
  fi

  local result
  result="$(python3 - "$TMUX_CONF" "$tag" "$new_key" <<'PY'
import re, sys
conf_path, tag, new_key = sys.argv[1], sys.argv[2], sys.argv[3]
with open(conf_path, "r", encoding="utf-8") as f:
    lines = f.readlines()

if tag == "prefix":
    old_prefix = ""
    for line in lines:
        if "# @bind:prefix" in line and "# @bind:prefix_send" not in line:
            m = re.match(r'^(\s*set(?:-option)?\s+-g\s+prefix\s+)(\S+)(.*)$', line)
            if m:
                old_prefix = m.group(2)
                break
    print(f"PREFIX\t{old_prefix}\t{new_key}")
    sys.exit(0)

for line in lines:
    if f"# @bind:{tag}" in line:
        m = re.match(r'^(\s*bind(?:-key)?(?:\s+-r)?\s+)(\S+)(\s+.*?)(# @bind:.*)$', line)
        if m:
            old_key = m.group(2)
            cmd = m.group(3).strip()
            print(f"BIND\t{old_key}\t{new_key}\t{cmd}")
            sys.exit(0)
sys.exit(1)
PY
)" || {
    msg "Binding tag '@bind:$tag' not found in ~/.tmux.conf"
    exit 1
  }

  local kind old_key
  kind="$(echo "$result" | cut -f1)"
  old_key="$(echo "$result" | cut -f2)"

  if [[ "$kind" == "PREFIX" ]]; then
    if ! tmux set-option -g prefix "$new_key" 2>/dev/null; then
      msg "Invalid tmux prefix key: $new_key"
      exit 1
    fi
    if [[ -n "$old_key" && "$old_key" != "$new_key" ]]; then
      tmux unbind-key "$old_key" 2>/dev/null || true
    fi
    tmux bind-key "$new_key" send-prefix

    python3 - "$TMUX_CONF" "$new_key" <<'PY'
import re, sys
conf_path, new_key = sys.argv[1], sys.argv[2]
with open(conf_path, "r", encoding="utf-8") as f:
    lines = f.readlines()
out = []
for line in lines:
    if "# @bind:prefix" in line and "# @bind:prefix_send" not in line:
        line = re.sub(r'^(\s*set(?:-option)?\s+-g\s+prefix\s+)\S+', rf'\g<1>{new_key}', line)
    elif "# @bind:prefix_send" in line:
        line = re.sub(r'^(\s*bind(?:-key)?\s+)\S+', rf'\g<1>{new_key}', line)
    out.append(line)
with open(conf_path, "w", encoding="utf-8") as f:
    f.writelines(out)
PY
    msg "Prefix changed: $old_key -> $new_key"
    exit 0
  fi

  # Validate new key binding with tmux by reloading after safe update or testing bind-key.
  local cmd_part
  cmd_part="$(echo "$result" | cut -f4-)"
  if ! tmux bind-key "$new_key" list-keys >/dev/null 2>&1; then
    msg "Invalid tmux key name: $new_key"
    exit 1
  fi
  tmux unbind-key "$new_key" 2>/dev/null || true

  if [[ -n "$old_key" && "$old_key" != "$new_key" ]]; then
    tmux unbind-key "$old_key" 2>/dev/null || true
  fi

  python3 - "$TMUX_CONF" "$tag" "$new_key" <<'PY'
import re, sys
conf_path, tag, new_key = sys.argv[1], sys.argv[2], sys.argv[3]
conf_key = r'\;' if new_key == ';' else new_key
with open(conf_path, "r", encoding="utf-8") as f:
    lines = f.readlines()
out = []
for line in lines:
    if f"# @bind:{tag}" in line:
        line = re.sub(r'^(\s*bind(?:-key)?(?:\s+-r)?\s+)\S+', lambda m: m.group(1) + conf_key, line, count=1)
    out.append(line)
with open(conf_path, "w", encoding="utf-8") as f:
    f.writelines(out)
PY

  tmux source-file "$TMUX_CONF"
  msg "Rebound $tag: $old_key -> $new_key"
}

show_prefix_menu() {
  local client_tty="${1:-}"
  local cur_prefix
  cur_prefix="$(get_bound_key "prefix")"
  local args=(-T "#[align=centre]Prefix Key (Current: $cur_prefix)" -x C -y C)
  [[ -n "$client_tty" ]] && args=(-c "$client_tty" "${args[@]}")

  args+=(
    "Ctrl+a (C-a)" a "run-shell -b \"$SELF rebind prefix 'C-a'\""
    "Ctrl+b (C-b)" b "run-shell -b \"$SELF rebind prefix 'C-b'\""
    "Ctrl+Space (C-Space)" s "run-shell -b \"$SELF rebind prefix 'C-Space'\""
    "Custom Prefix Key..." c "command-prompt -p 'New prefix key (e.g. C-a, C-b):' -I '$cur_prefix' \"run-shell -b \\\"$SELF rebind prefix '%%'\\\"\""
  )
  tmux display-menu "${args[@]}"
}

show_menu() {
  local client_tty="${1:-}"
  local k_prefix k_reload k_sh k_sv k_nw k_rw k_rp k_pl k_pd k_pu k_pr k_col k_ses k_kb
  k_prefix="$(get_bound_key prefix)"
  k_reload="$(get_bound_key reload)"
  k_sh="$(get_bound_key split_h)"
  k_sv="$(get_bound_key split_v)"
  k_nw="$(get_bound_key new_window)"
  k_rw="$(get_bound_key rename_window)"
  k_rp="$(get_bound_key rename_pane)"
  k_pl="$(get_bound_key pane_left)"
  k_pd="$(get_bound_key pane_down)"
  k_pu="$(get_bound_key pane_up)"
  k_pr="$(get_bound_key pane_right)"
  k_col="$(get_bound_key colors)"
  k_ses="$(get_bound_key sessions)"
  k_kb="$(get_bound_key keybinds)"

  local args=(-T "#[align=centre]Change Keybindings" -x C -y C)
  [[ -n "$client_tty" ]] && args=(-c "$client_tty" "${args[@]}")

  args+=(
    "Prefix Key         [$k_prefix]" p "run-shell -b \"$SELF prefix-menu '#{client_tty}'\""
    "Reload Config      [$k_reload]" r "command-prompt -p 'Key for Reload:' -I '$k_reload' \"run-shell -b \\\"$SELF rebind reload '%%'\\\"\""
    "Split Horizontal   [$k_sh]" h "command-prompt -p 'Key for Split H:' -I '$k_sh' \"run-shell -b \\\"$SELF rebind split_h '%%'\\\"\""
    "Split Vertical     [$k_sv]" v "command-prompt -p 'Key for Split V:' -I '$k_sv' \"run-shell -b \\\"$SELF rebind split_v '%%'\\\"\""
    "New Panel (Window) [$k_nw]" c "command-prompt -p 'Key for New Panel:' -I '$k_nw' \"run-shell -b \\\"$SELF rebind new_window '%%'\\\"\""
    "Rename Panel       [$k_rw]" R "command-prompt -p 'Key for Rename Panel:' -I '$k_rw' \"run-shell -b \\\"$SELF rebind rename_window '%%'\\\"\""
    "Rename Pane        [$k_rp]" T "command-prompt -p 'Key for Rename Pane:' -I '$k_rp' \"run-shell -b \\\"$SELF rebind rename_pane '%%'\\\"\""
    "Pane Left          [$k_pl]" 1 "command-prompt -p 'Key for Pane Left:' -I '$k_pl' \"run-shell -b \\\"$SELF rebind pane_left '%%'\\\"\""
    "Pane Down          [$k_pd]" 2 "command-prompt -p 'Key for Pane Down:' -I '$k_pd' \"run-shell -b \\\"$SELF rebind pane_down '%%'\\\"\""
    "Pane Up            [$k_pu]" 3 "command-prompt -p 'Key for Pane Up:' -I '$k_pu' \"run-shell -b \\\"$SELF rebind pane_up '%%'\\\"\""
    "Pane Right         [$k_pr]" 4 "command-prompt -p 'Key for Pane Right:' -I '$k_pr' \"run-shell -b \\\"$SELF rebind pane_right '%%'\\\"\""
    "Theme Colors Menu  [$k_col]" P "command-prompt -p 'Key for Colors:' -I '$k_col' \"run-shell -b \\\"$SELF rebind colors '%%'\\\"\""
    "Session Slots Menu [$k_ses]" S "command-prompt -p 'Key for Sessions:' -I '$k_ses' \"run-shell -b \\\"$SELF rebind sessions '%%'\\\"\""
    "Keybindings Menu   [$k_kb]" K "command-prompt -p 'Key for Keybindings:' -I '$k_kb' \"run-shell -b \\\"$SELF rebind keybinds '%%'\\\"\""
  )

  tmux display-menu "${args[@]}"
}

cmd="${1:-menu}"
shift || true
case "$cmd" in
  menu) show_menu "${1:-}" ;;
  prefix-menu) show_prefix_menu "${1:-}" ;;
  rebind) rebind_tag "${1:-}" "${2:-}" ;;
  *)
    msg "Unknown keybindings command: $cmd"
    exit 1
    ;;
esac
