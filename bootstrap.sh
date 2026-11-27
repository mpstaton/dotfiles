#!/usr/bin/env bash
# bootstrap.sh — link this repo's configs into place on a new (or existing) machine.
#
#   ./bootstrap.sh --dry-run   show what would happen, change nothing
#   ./bootstrap.sh             install packages (macOS: Brewfile) and create symlinks
#   ./bootstrap.sh --no-pkgs   symlinks only
#
# Safe to re-run. Anything already at a target that is NOT our symlink is moved to
# ~/.dotfiles-backup/<timestamp>/ first — never deleted.
#
# Deliberately NOT linked (machine-local or app-managed state):
#   gh/        — hosts.yml holds your GitHub login token
#   raycast/   — Raycast's own compiled extensions + AI state; sync via Raycast itself
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
DRY=0; PKGS=1
for arg in "$@"; do
  case "$arg" in
    --dry-run|-n) DRY=1 ;;
    --no-pkgs)    PKGS=0 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

# source (relative to repo)  ->  target
LINKS=(
  "zsh/zshrc|$HOME/.zshrc"
  "atuin|$HOME/.config/atuin"
  "fish|$HOME/.config/fish"
  "ghostty|$HOME/.config/ghostty"
  "helix|$HOME/.config/helix"
  "nushell|$HOME/.config/nushell"
  "nvim|$HOME/.config/nvim"
  "oh-my-posh|$HOME/.config/oh-my-posh"
  "starship|$HOME/.config/starship"
  "superfile|$HOME/.config/superfile"
)

run() { if [ "$DRY" = 1 ]; then echo "  [dry-run] $*"; else "$@"; fi; }

# --- packages ---------------------------------------------------------------
if [ "$PKGS" = 1 ]; then
  case "$(uname -s)" in
    Darwin)
      if command -v brew >/dev/null; then
        echo "==> brew bundle (Brewfile)"
        run brew bundle --file="$DOTFILES/Brewfile"
      else
        echo "!! Homebrew not installed — see https://brew.sh, then re-run." >&2
      fi ;;
    Linux)
      echo "==> Linux: no package step. Install the tools listed in Brewfile with your"
      echo "    package manager (pacman/yay on Omarchy), or re-run with --no-pkgs." ;;
  esac
fi

# --- symlinks ---------------------------------------------------------------
echo "==> linking"
for pair in "${LINKS[@]}"; do
  src="$DOTFILES/${pair%%|*}"; dst="${pair##*|}"
  if [ ! -e "$src" ]; then echo "  skip  $dst (no $src)"; continue; fi
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    echo "  ok    $dst"; continue
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    echo "  back  $dst -> $BACKUP/"
    run mkdir -p "$BACKUP"
    run mv "$dst" "$BACKUP/"
  fi
  run mkdir -p "$(dirname "$dst")"
  run ln -s "$src" "$dst"
  echo "  link  $dst -> $src"
done

[ "$DRY" = 1 ] && echo "==> dry run only; nothing changed." || echo "==> done. Open a new shell to pick up ~/.zshrc."
