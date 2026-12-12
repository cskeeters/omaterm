# omaterm

`omaterm` sets the colors in the current terminal according to [color themes](https://github.com/omacom/omarchy/tree/quattro/themes) curated by the [Omarchy](https://omarchy.org/) project.  Omarchy is not a requirement of this tool.

Pick a terminal theme with [`fzf`](https://github.com/junegunn/fzf), get a live preview as you move through the list, and have the theme applied to your terminal window instantly — plus persisted so it's the current theme everywhere else.

One script, no dependencies beyond `fzf`, works under bash 3.2+ and zsh.

<img src="omaterm-demo.gif" alt="omaterm demo: downloading themes, applying them live, and the fzf picker" width="800">

## Install

```bash
./omaterm --install
```

This copies the script to `~/.local/bin/omaterm` and writes a completion file to `~/.config/bash_completion.d/omaterm` (so theme names and flags complete with `<TAB>`).

### Shell completion

The completion file works with both bash and zsh:

**bash** — nothing to do if your `~/.bashrc` sources `~/.config/bash_completion.d/*` (many do). Start a new shell.

**zsh** — zsh doesn't read that directory, so source the file from `~/.zshrc`:

```zsh
# omaterm completion (needs the zsh completion system loaded first)
autoload -Uz compinit && compinit
source ~/.config/bash_completion.d/omaterm
```

If your zsh setup already runs `compinit` (oh-my-zsh, zinit, etc.), just add the `source` line after it. If compinit was never loaded, the file loads silently and does nothing — no errors.

## Usage

```bash
omaterm                  # interactive fzf picker with live preview
omaterm nord             # apply a theme by name
omaterm tokyo-night      # ...
omaterm ~/.config/omarchy/themes/gruvbox   # apply a theme directory
omaterm some/file.toml   # apply any colors.toml as-is
omaterm --apply          # re-apply the currently persisted theme
```

### The picker

Running `omaterm` with no arguments opens an fzf list of all themes. As you move the cursor, each theme is applied to your window in real time, so you can see the full palette — prompt, ls colors, everything — before committing.  Hit **Esc** to cancel and your previous theme is restored.

### Extended 256-color palette (on by default)

Some terminals (or tmux configurations) don't generate a full 256-color palette from your theme's 16 base colors, so programs that use colors 16–255 look off. omaterm fixes that **by default**: it generates all 240 extended colors (a 216-color cube plus a 24-step grayscale ramp) from the theme's base 16 using trilinear interpolation in CIELAB space, and pushes them to the terminal via OSC 4 escape sequences.

The idea comes from [Jake Stewart's gist](https://gist.github.com/jake-stewart/0a8ea46159a7da2c808e5be2177e1783) — thanks, Jake!

To skip the extended palette entirely (or if your terminal already handles 256 colors):

```bash
omaterm --no-interpolate nord
```

(`--interpolate` is still accepted but is now a no-op — it's the default.)

## Where things live

| Path | Purpose |
| --- | --- |
| `~/.config/omarchy/themes/<name>/colors.toml` | theme definitions (TOML, `key = "#hex"`) |
| `~/.local/state/omarchy/current/theme/colors.toml` | the currently selected theme (a byte copy) |

Override with `OMARCHY_THEMES_DIR` / `OMARCHY_STATE_DIR` if you keep themes elsewhere. Themes may also carry `neovim.lua`, `preview.png`, `vscode.json`, etc.; only `colors.toml` is used by omaterm.

Drop a new directory with a `colors.toml` into the themes dir and it shows up in the picker — nothing else to configure.

### Syncing upstream themes

```bash
omaterm --download-themes
```

Downloads the theme collection from the [omacom/omarchy](https://github.com/omacom/omarchy) repo (every file under `themes/`, including previews and editor configs) into your themes dir. Existing themes are overwritten with the upstream version, but **nothing is ever removed** — custom themes and extra files you've added survive. The source repo/branch can be overridden with `OMARCHY_THEMES_REPO` and `OMARCHY_THEMES_BRANCH`.

## Sourcing instead of executing

Source the script to apply the theme *and* export the colors into your current shell session (bash or zsh):

```bash
source omaterm nord
```

Exported variables:

| Variable | Contents |
| --- | --- |
| `OMARCHY_THEME` | theme name |
| `OMARCHY_THEME_DIR` | source directory of the theme |
| `OMARCHY_COLORS_FILE` | path to the colors.toml that was applied |
| `OMARCHY_BACKGROUND` / `OMARCHY_FOREGROUND` / `OMARCHY_ACCENT` | key hex colors (with `#`) |
| `OMARCHY_COLOR_<KEY>` | every entry in colors.toml, uppercased (e.g. `OMARCHY_COLOR_BASE0A`) |

Useful for prompt themes, tool configs, or anything else that wants to know the current palette.

## How it works

- Parses the theme's `colors.toml` and resolves a full ANSI 0–15 palette with sensible fallbacks.
- Builds the escape sequences (palette 0–15, foreground, background, cursor) into a single batch and writes them to the terminal in **one** atomic write — so a preview interrupted mid-flight can never leave a half-applied theme.
- Runs inside tmux transparently (sequences are wrapped in passthrough).
- Copies the chosen theme to the state file, so the selection persists.

## Requirements

- `fzf`
- bash 3.2+ or zsh
- `curl` (only for `--download-themes`)
