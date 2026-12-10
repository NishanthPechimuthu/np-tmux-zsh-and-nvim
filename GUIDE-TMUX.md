# Tmux Guide

This guide covers all features configured in [~/.tmux.conf](file:///home/nishanth/.tmux.conf) and helper scripts in `~/.tmux/scripts/`.

> **Prefix key:** `Ctrl+a` (press `Ctrl+a`, release, then press the command key).  
> Press `Ctrl+a` then `r` at any time to reload `~/.tmux.conf`.

---

## 1. Panels (Windows) & Split Panes

### Creating & Switching
| Action | Shortcut |
| --- | --- |
| New panel (window) | `Ctrl+a c` |
| Next / previous panel | `Shift+Right` / `Shift+Left` (or `Ctrl+a n` / `Ctrl+a p`) |
| Click panel in bottom bar | Left-click on `1:zsh*` etc. |
| Split left / right | `Ctrl+a \|` |
| Split top / bottom | `Ctrl+a -` |
| Move between panes | `Ctrl+a h` / `j` / `k` / `l` (or click with mouse) |
| Resize pane (repeatable) | `Ctrl+a H` / `J` / `K` / `L` (5 cells per press) |
| Zoom / unzoom active pane | `Ctrl+a z` |

### Renaming Panels & Panes
- **Rename panel (window in bottom bar):**
  - Double-click the window name in the bottom status bar, **or**
  - Press `Ctrl+a R` (or `Ctrl+a ,`), type the new name, and press `Enter`, **or**
  - Right-click the window in the bottom status bar and choose **Rename**.
- **Rename active pane title:**
  - Press `Ctrl+a T`, type the title, and press `Enter`.
- **Rename current session (`[main]` on bottom-left):**
  - Press `Ctrl+a $`.

---

## 2. Save & Continue Sessions (1–5 Slots)

You can save up to **5 independent session snapshots** (`Slot 1` through `Slot 5`) using `tmux-resurrect` via [~/.tmux/scripts/session-slots.sh](file:///home/nishanth/.tmux/scripts/session-slots.sh). Each slot saves the active session's panels (windows), split pane layouts, pane working directories, pane titles, and pane scrollback contents.

Press **`Ctrl+a S`** to open the **Saved Sessions (Max 5)** menu:

| Menu Key | Action |
| --- | --- |
| `1` – `5` | **Continue** Slot 1–5 (switches to the session if running, or restores it from disk if closed) |
| `s` then `1` – `5` | **Save** the current session and all its panels/panes into Slot 1–5 |
| `L` then `1` – `5` | **Reload** Slot 1–5 from disk (reverts an already-open session back to its saved snapshot) |
| `d` then `1` – `5` | **Delete** a saved slot |
| `a` | **Save ALL** open sessions (`tmux-resurrect` global snapshot) |
| `r` | **Restore** last global all-sessions snapshot |

- Slot snapshots are stored in `~/.local/share/tmux/slots/slot-1` through `slot-5`.
- `tmux-resurrect` (`Ctrl+a Ctrl+s` / `Ctrl+a Ctrl+r`) and `tmux-continuum` background auto-save (`@continuum-save-interval '15'`) are also enabled in `~/.tmux.conf`.

---

## 3. Changing the Primary & Background Colors

Press **`Ctrl+a P`** to open the **Tmux Colors** menu ([~/.tmux/scripts/theme.sh](file:///home/nishanth/.tmux/scripts/theme.sh)):

- Pick a built-in primary accent preset (`g` Green `#abe8b3`, `b` Blue `#89b4fa`, `m` Mauve `#cba6f7`, `p` Pink `#f265ad`, `o` Peach `#fab387`, `t` Teal `#94e2d5`).
- Choose **`c` Custom Primary Hex...** to enter any `#RRGGBB` hex color for the bottom status bar and active pane border.
- Choose **`B` Custom Background Hex...** to enter any `#RRGGBB` hex color for the pane background.

Selected colors apply immediately **and** update `@primary_color` / `@bg_color` in `~/.tmux.conf` so they persist across restarts. You can also edit those two lines directly in `~/.tmux.conf` and reload with `Ctrl+a r`.

---

## 4. Changing Keybindings

Press **`Ctrl+a K`** to open the **Change Keybindings** menu ([~/.tmux/scripts/keybindings.sh](file:///home/nishanth/.tmux/scripts/keybindings.sh)):

1. Select any listed action (shows its current key in `[...]`), including **Prefix Key** (`C-a`, `C-b`, `C-Space`, or custom), **Reload Config**, **Split Horizontal/Vertical**, **New/Rename Panel**, **Rename Pane**, **Pane Left/Down/Up/Right**, **Theme Colors Menu**, **Session Slots Menu**, or **Keybindings Menu**.
2. Enter the new tmux key token (for example `W`, `C-b`, `|`, `M-n`) and press `Enter`.
3. The binding is validated, applied immediately, and saved to the corresponding `# @bind:<id>` line in `~/.tmux.conf`.

> If editing `~/.tmux.conf` manually, keep the `# @bind:...` comments at the end of those lines so `Ctrl+a K` can continue reading and updating them.

---

## 5. Copy Mode & Mouse

- **Enter copy mode:** `Ctrl+a [` (or scroll up with the mouse wheel)
- **Vi selection:** `v` to start selection, `y` to copy and exit (`wl-copy` is used automatically when Wayland clipboard is available, alongside terminal OSC 52 clipboard)
- **Paste:** `Ctrl+a ]`
- **Detach session (keep running in background):** `Ctrl+a d`
- **Reattach later:** `tmux attach -t main` (or simply open a new terminal; `~/.zshrc` auto-attaches to `main`)
