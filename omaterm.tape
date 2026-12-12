# omaterm demo tape.
# Render with:  ./render-demo.sh
# (that wrapper runs vhs with a clean environment: a scratch HOME so no rc
#  files load and the default ~/.config/omarchy paths are sandboxed, a plain
#  "\W $" prompt, and no inherited PROMPT_COMMAND hooks)
#
# The first command drops the session into script(1)'s pty so the tool's
# /dev/tty writes (the live recolor) reach the recording; it is typed fast
# and cleared immediately so nothing technical is visible. The recolor
# lands ~1-2s after a command due to pty relay, hence the longer sleeps
# in the apply scenes.

Output omaterm-demo.gif
Require curl
Require fzf

Set Shell "bash"
Set FontFamily "Menlo"
Set FontSize 26
Set Width 1600
Set Height 700
Set TypingSpeed 40ms
Set Margin 0
Set Padding 0
# NB: fps < 20 breaks OSC color updates in vhs 2.0 (recolors never land)
Set Framerate 20

# dark starting palette so the theme recolors are obvious
Set Theme {"Background": "#1a1b26", "Foreground": "#c0caf5", "Cursor": "#c0caf5", "Black": "#15161e", "Red": "#f7768e", "Green": "#9ece6a", "Yellow": "#e0af68", "Blue": "#7aa2f7", "Magenta": "#bb9af7", "Cyan": "#7dcfff", "White": "#a9b1d6", "BrightBlack": "#414868", "BrightRed": "#f7768e", "BrightGreen": "#9ece6a", "BrightYellow": "#e0af68", "BrightBlue": "#7aa2f7", "BrightMagenta": "#bb9af7", "BrightCyan": "#7dcfff", "BrightWhite": "#c0caf5"}

# --- session setup (flashes by, then is cleared) ------------------------------

Type@1ms "exec script -q /dev/null bash -i"
Enter
Type@1ms "clear"
Enter
Sleep 500ms

# --- banner ------------------------------------------------------------------

Type "echo 'omaterm — fzf theme picker: live preview + interpolated 256-color palette'"
Enter
Sleep 1500ms

# No OMARCHY_*_DIR exports needed: render-demo.sh gives the session a scratch
# HOME, so the default paths (~/.config/omarchy/themes, ~/.local/state/omarchy)
# are already sandboxed inside the recording. Nothing to configure.

# --- download the theme collection ------------------------------------------

Type "# pull the full theme collection from upstream (omarchy/omarchy)"
Enter
Sleep 500ms
Type "./omaterm --download-themes"
Enter
Sleep 9000ms

# --- apply by theme name ----------------------------------------------------
Type "# 256-color palette, as swatches"
Enter
Sleep 500ms
Type 'for i in $(seq 0 255); do printf "\033[48;5;%dm \033[0m" $i; done; echo'
Enter
Sleep 2500ms

Type "# apply a theme by name — the whole window recolors"
Enter
Sleep 500ms
Type "./omaterm nord"
Enter
Sleep 3000ms

Type "./omaterm gruvbox"
Enter
Sleep 3000ms

# --- the fzf picker ----------------------------------------------------------

Type "# no args opens the picker; type to filter, Enter to choose"
Enter
Sleep 500ms
Type "./omaterm"
Enter
Sleep 1500ms

Type "tokyo"
Sleep 1500ms
Enter
Sleep 2500ms

# --- sourced mode ------------------------------------------------------------

Type "# sourcing applies the theme and exports OMARCHY_* vars"
Enter
Sleep 500ms
Type "source ./omaterm nord"
Enter
Sleep 1500ms
Type 'echo "OMARCHY_THEME=$OMARCHY_THEME"'
Enter
Sleep 500ms
Type 'echo "OMARCHY_ACCENT=$OMARCHY_ACCENT"'
Enter
Sleep 500ms
Type 'echo "OMARCHY_BACKGROUND=$OMARCHY_BACKGROUND"'
Enter
Sleep 10000ms
