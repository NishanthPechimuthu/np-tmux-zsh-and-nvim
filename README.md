# Terminal Setup (Zsh + Tmux)

Clean Catppuccin Mocha–inspired terminal configuration for **Zsh** and **Tmux** with a two-line right-clock prompt, bottom tmux status bar, **1–5 saved session slots**, live **primary color switching**, and interactive **keybinding customization**.

## Files

| Path | Purpose |
| --- | --- |
| [~/.zshrc](file:///home/nishanth/.zshrc) | Interactive Zsh config, two-line prompt with flush-right `HH:MM:SS` clock, git status, aliases, and auto-attach to tmux |
| [~/.tmux.conf](file:///home/nishanth/.tmux.conf) | Tmux config: `Ctrl+a` prefix, theme colors, mouse/vi copy mode, custom menus, and TPM plugins |
| [~/.tmux/scripts/session-slots.sh](file:///home/nishanth/.tmux/scripts/session-slots.sh) | Save, continue, reload, and delete up to 5 session+panel snapshots (`~/.local/share/tmux/slots/slot-1` .. `slot-5`) |
| [~/.tmux/scripts/theme.sh](file:///home/nishanth/.tmux/scripts/theme.sh) | Live primary & background color switcher that persists `@primary_color` and `@bg_color` into `~/.tmux.conf` |
| [~/.tmux/scripts/keybindings.sh](file:///home/nishanth/.tmux/scripts/keybindings.sh) | Interactive keybinding editor that updates running bindings and persists changes to `# @bind:...` lines in `~/.tmux.conf` |
| [GUIDE-TMUX.md](file:///home/nishanth/GUIDE-TMUX.md) | Complete tmux reference and step-by-step usage guide |

## Visual Style

- **Background / Foreground**: `#1e1e2e` / `#cdd6f4`, steady rosewater block cursor (`#f5e0dc`)
- **Primary Accent**: `#abe8b3` (bottom status bar & active pane border; changeable via `Ctrl+a P`)
- **Inactive Pane Border**: `#b9b8ca`
- **Zsh Prompt**:
  - Line 1: directory (`%~` in `#7dc9e8`), optional git branch/status (`vcs_info`), and flush-right clock (`%H:%M:%S` in `#6c7086`) that realigns on pane resize (`TRAPWINCH`)
  - Line 2: `❯` in `#f265ad` (`#f38ba8` on non-zero exit, with `exit <code>` on the right)

## Quick Start

1. Reload Zsh in open shells:
   ```zsh
   source ~/.zshrc
   ```
2. Reload Tmux inside an active session:
   - Press `Ctrl+a` then `r`
3. Essential menus (prefix `Ctrl+a`):
   - `Ctrl+a S` — Save & continue **1–5 session slots** (panels, splits, layouts, working dirs, pane contents)
   - `Ctrl+a P` — Change **primary / background color** live and persist to `~/.tmux.conf`
   - `Ctrl+a K` — Change **prefix and keybindings** live and persist to `~/.tmux.conf`
   - `Ctrl+a R` (or double-click a tab in the bottom bar) — Rename a panel/window

See [GUIDE-TMUX.md](file:///home/nishanth/GUIDE-TMUX.md) for the full tmux workflow and keybinding reference.
