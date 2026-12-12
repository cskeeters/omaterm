# AGENTS.md

Notes for AI agents working in this repo. Read this before touching the script.

## Project

One executable script: `omaterm`. It offers an fzf theme picker with
live color preview, persists the chosen theme to
`~/.local/state/omarchy/current/theme/colors.toml`, and applies it to the
terminal/shell via OSC escape sequences (palette 0–15, fg, bg, cursor).

No build system, no test framework, no package manifest. Only dependency at
runtime: `fzf` (installed via Homebrew). The script also works when **sourced**
(bash or zsh), exporting `OMARCHY_*` variables into the current shell.

**There is no git repository here. Do not `git init` unless the user explicitly
asks.** (An earlier agent started one unprompted; the user did not want it.)

## Environment

- Themes live in `~/.config/omarchy/themes/<name>/colors.toml` (TOML with
  `key = "#hex"` values; some themes also carry neovim.lua, preview.png,
  vscode.json, keyboard.rgb, shell.lock.toml — only colors.toml is used).
  Override with `OMARCHY_THEMES_DIR`.
- Persisted current theme: `~/.local/state/omarchy/current/theme/colors.toml`
  (byte copy of the chosen theme's file). Override with `OMARCHY_STATE_DIR`.
- **The user's current theme is nord.** Any test that writes the state file
  must restore it afterwards: `./omaterm nord`.
- The user has global `FZF_DEFAULT_OPTS` (its own `--preview`, `--height`,
  `--border`, key binds). The script passes its own options on fzf's command
  line, which override the defaults — keep that precedence intact.

## Script architecture (single file, ~360 lines)

- `COLORS` — global string of `key=hex\n` lines (no leading `#`).
- `PALETTE` — global string, resolved ANSI 0–15, one hex per line.
- `EXT_PALETTE` — global string, generated 256-palette entries 16–255, one
  hex per line (line `i` = index `16+i`); only filled when `$INTERPOLATE`.
- `INTERPOLATE` — global, **defaults to 1** (interpolation is on by default).
  `--no-interpolate` (anywhere in the args) clears it; `--interpolate` is
  kept as a no-op for backwards compat. `_omarchy_main` strips both flags
  and rebuilds the positional params. `--preview` interpolates too (user
  decision, 2026-12-12 — a ~0.1s preview delay is acceptable to them;
  `pick_theme` propagates `--no-interpolate` to the preview subprocess).
  (Superseded later the same day: the `--preview` branch now force-clears
  `INTERPOLATE` — previews are base-16-only again; see rule 8.)
- `CV` — global, result of the last `cget` (pure-builtin lookup, no
  subprocesses; sets `CV`, prints nothing).
- `BATCH` / `ESC` — global; escape-sequence batch built with real ESC bytes.
- `parse_colors <file>` → fills `COLORS` (quote-aware; see rules below).
- `resolve_palette` → fills `PALETTE` with semantic-color fallbacks.
- `interpolate_palette` — the `--interpolate` engine: builds `EXT_PALETTE`
  (216-color cube + 24-step gray ramp) from `PALETTE` rows 0–7 by trilinear
  CIELAB interpolation (port of jake-stewart's gist). Pure integer
  fixed-point, no floats/subprocesses (see rules below).
- `build_theme_batch` → fills `BATCH` (tmux passthrough when `$TMUX` set);
  appends OSC 4 for 16–255 via `interpolate_palette` when `$INTERPOLATE`.
  All sequences go through `append_batch_seq` (one helper, tmux-aware).
- `emit_theme_colors` → writes `BATCH` to `/dev/tty` in ONE printf (stdout
  fallback when no tty).
- `apply_theme <file>` = parse + resolve + emit.
- `preview_theme <theme>` = swatches to stdout (fzf pane) + emit to tty.
- `_omarchy_main` — arg handling: `--interpolate`/`--no-interpolate`
  (modifiers, stripped from anywhere in the args; interpolation defaults to
  on), `--preview <theme>` (internal, used by fzf `--preview`; force-clears
  `INTERPOLATE` to stay fast), `--themes` (list
  theme names), `--complete [word]`
  (prints flag/theme candidates for the completion function),
  `--download-themes` (`_download_themes`: one GitHub trees-API call lists
  blobs under `themes/` on omacom/omarchy@quattro, then curl each file from
  raw.githubusercontent — overwrites but never deletes, so custom themes like
  default-dark survive; source overridable via `OMARCHY_THEMES_REPO` /
  `OMARCHY_THEMES_BRANCH`), `--install`
  (copies the script to `~/.local/bin/omaterm` and writes a **bash+zsh
  polyglot** completion file to `~/.config/bash_completion.d/omaterm`:
  the bash branch (`complete -F`) is what bash-completion.d consumes; zsh
  never reads that dir, so zsh users source the same file from ~/.zshrc
  after compinit and get the compdef/compadd branch. Both branches are
  parseable by both shells — verify with `bash -n`/`zsh -n` before touching
  them. `OMARCHY_BIN_DIR` / `OMARCHY_COMPLETION_DIR` override), colors-file path (apply as-is), theme
  directory, theme name, or fzf picker when no arg. Cancel (Esc) restores the
  persisted theme.
- Bottom of file: sourced-vs-executed dispatch (`(return 0 2>/dev/null)`).
  Sourced mode never calls `exit` and exports `OMARCHY_*` vars.

## Hard-won rules — do not regress these

1. **Escape sequences: real ESC bytes only.** Build with `ESC=$'\033'` and
   emit with `printf '%s'`. NEVER build literal `\033` text and expand with
   `printf '%b'`: `\\` collapses to `\` inside double quotes, so a sequence's
   trailing `\` merges with the next sequence's leading `\033` during %b
   expansion, eating the ESC of every subsequent sequence — the user sees raw
   `\033]4;...` text on screen. This exact bug shipped once; don't repeat it.
2. **Emit atomically, one write.** All sequences go into one `BATCH` string
   and one printf. fzf kills the previous preview process when the cursor
   moves; multiple writes produce half-applied themes (e.g., ANSI 15/fg/bg
   from the *previous* theme while palette 0–14 is the new one). The user
   diagnosed this symptom precisely — treat similar reports seriously.
3. **Keep the fzf preview fast (~35ms budget).** `cget` must stay pure
   builtin string matching; use the eval-guarded `hex_rgb` fast path. Never
   add per-color subprocess spawns (grep/cut per lookup) — the preview will
   be killed before it finishes and colors will lag the cursor.
4. **Portability: no bash-only syntax in code zsh must parse.** No
   associative arrays (`COLORS`/`PALETTE` are newline strings + `CV`), no
   `${!arr[@]}`, no `${var:0:2}` outside the `eval` guard (see `hex_rgb`).
   Script path: `${BASH_SOURCE[0]:-$0}` for bash, `eval '${(%):-%x}'` for zsh.
5. **When sourced, `return` — never `exit`** (exit would kill the user's
   interactive shell). Same inside every function.
6. **colors.toml parsing order:** values are quoted and contain `#`
   (`red = "#bf616a"`). Extract the quoted value first, then strip the
   leading `#`. Do NOT strip `#...` as a comment before quote handling —
   that was an early bug that emptied every color.
7. **Preview and apply must emit identical bytes.** Both go through
   parse → resolve → build_theme_batch. Preview reads the theme-dir file;
   apply reads the persisted state copy. If you change parsing for one
   path, it changes for both — verify with the parity test below.
8. **`--interpolate` math is integer fixed-point only.** Shell arithmetic
   has no floats, so the CIELAB pipeline uses: linear/companded RGB and LAB
   `f(t)` in 16.16 (`value * 65536`), LAB L/a/b scaled ×1000, cube/gray lerps
   as `k/5` and `k/25` numerators with truncating division. sRGB↔linear uses
   the `LIN_TABLE` string (exact for 8-bit input) + `lin_get`/`hex_get`
   (eval-guarded arrays, no subprocess). The `^(1/2.4)` power is
   `x^(5/12) = (cbrt(x)^(1/4))^5` via binary-search cbrt + Newton `fsqrt16`.
   Verified against a float reference: max channel error 1/255 across all
   25 themes. It costs ~130ms per generation and is on **by default**
   everywhere, including the fzf preview (user request, 2026-12-12 — they
   explicitly accepted the ~0.1s preview delay after I flagged rule 3's
   ~35ms budget; don't re-litigate it, but the atomic single-write batch
   (rule 2) is what makes killed-mid-preview safe). Don't "optimize" it
   into per-color subprocess spawns (rule 3).
   (Superseded later the same day: the `--preview` branch now force-clears
   `INTERPOLATE` — previews are base-16-only again, per the user's final
   call after trying both. Don't flip-flop it back without asking.)
9. **zsh `hex_rgb` needs `16#$(...)`, not `16$(...)`.** The zsh fallback
   branch parses hex via `cut`; without the `#` prefix zsh reads `162e` as a
   malformed number ("bad math expression"). bash uses the eval-guarded
   `${1:0:2}` fast path and was never affected — this latent bug only shows
   up when zsh actually calls `hex_rgb` (e.g. sourced `--interpolate`).

## Testing without a TTY

fzf needs a TTY, so test the pieces directly:

```bash
bash -n omaterm                      # syntax

# Batch structure (expect 2N real ESC bytes, N ST terminators, 0 literal "\033"):
bash -c '
source ./omaterm __no_such_theme__ 2>/dev/null   # defines functions, main errors out harmlessly
parse_colors ~/.config/omarchy/themes/tokyo-night/colors.toml
resolve_palette
build_theme_batch
printf "%s" "$BATCH" | od -c | head'

# Preview/apply parity: build BATCH from the theme file and from a copy of
# the state file; the strings must be identical.

# --interpolate: EXT_PALETTE must be 240 lines; spot-check against a float
# reference (max channel error should be <=1/255):
bash -c '
source ./omaterm __no_such_theme__ 2>/dev/null
parse_colors ~/.config/omarchy/themes/nord/colors.toml
resolve_palette
interpolate_palette
printf "%s\n" "$EXT_PALETTE" | wc -l        # expect 240
printf "%s\n" "$EXT_PALETTE" | head -1'     # expect 2e3440 (nord bg = cube corner 0)

./omaterm --preview nord              # swatch rendering
./omaterm tokyo-night                 # exec: theme name
./omaterm ~/.config/omarchy/themes/nord   # exec: theme dir
bash -c 'source ./omaterm nord; echo "$OMARCHY_THEME $OMARCHY_ACCENT"'
/bin/zsh -c 'source ./omaterm nord; echo "$OMARCHY_THEME $OMARCHY_ACCENT"'
/bin/bash -c 'source ./omaterm nord; echo "$OMARCHY_THEME"'   # bash 3.2

./omaterm nord                        # ALWAYS restore at the end
```

Note: in a non-TTY context the tty write falls back to stdout, so exec tests
may emit sequences to a redirected file — that's expected, not a bug.

## Working style (this user)

- Very terse, conversational prompts ("lg", "Much better"); expects the agent
  to investigate and act without asking clarifying questions.
- Watches terminal rendering closely and reports visual symptoms with unusual
  precision ("text uses ANSI 15 from the prior preview", "escape characters
  missing"). These reports have pinpointed real bugs every time — reproduce at
  the byte level before theorizing.
- When asked "why", explain the mechanism plainly; when a symptom is
  reported, verify with a test rather than guessing.
- Leave no debris: no stray git repos, no test artifacts, and the state file
  back to nord.
