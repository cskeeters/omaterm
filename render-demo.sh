#!/bin/bash
# Render omaterm-demo.gif in a clean, vanilla bash session.
#
# vhs inherits the invoking terminal's environment, so without this wrapper
# the recording picks up the user's PROMPT_COMMAND (autojump/ghostty hooks),
# custom PS1, ~/.bashrc, and cwd paths. The overrides give the tape:
#   - an empty scratch HOME  -> no rc files loaded, and omaterm's default
#     paths (~/.config/omarchy/themes, ~/.local/state/omarchy) are sandboxed
#     inside the recording — no OMARCHY_*_DIR exports needed on screen
#   - PS1='\W \$ '           -> plain "dirname $" prompt, no home/cwd paths
#   - empty PROMPT_COMMAND   -> no per-prompt hooks
set -eu
cd "$(dirname "$0")"

scratch_home="$(mktemp -d)"
trap 'rm -rf "$scratch_home"' EXIT

HOME="$scratch_home" PS1='\W \$ ' PROMPT_COMMAND= vhs omaterm.tape