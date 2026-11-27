# dotfiles

Shell, editor, and terminal configs shared across my three laptops (two Macs, one
Omarchy/Asahi Linux). The repo lives at `~/code/dotfiles`, and the real config locations
are symlinks into it, so editing a config *is* editing the repo.

## New machine setup

```sh
git clone https://github.com/mpstaton/dotfiles.git ~/code/dotfiles
cd ~/code/dotfiles
./bootstrap.sh --dry-run   # preview: shows every move and link, changes nothing
./bootstrap.sh             # macOS: brew bundle, then symlinks. Linux: symlinks only
./bootstrap.sh --no-pkgs   # symlinks only (skip brew)
```

- It's safe to re-run. Links that are already correct show `ok`.
- Anything already at a target gets moved to `~/.dotfiles-backup/<timestamp>/`, never deleted. To undo, delete the symlink and move the backup back.
- **macOS:** install [Homebrew](https://brew.sh) first. If an app (e.g. Raycast) was installed outside Homebrew, run `brew install --cask --adopt <name>` once so `brew bundle` stops flagging it.
- **Linux / Omarchy:** there's no package step. Install the tools in `Brewfile` with `pacman`/`yay`. Run `--dry-run` first: Omarchy ships its own `nvim` and `ghostty` configs, so you may want to remove those entries from `LINKS` in `bootstrap.sh` before linking.

## What's in here

| Path | Linked to | Notes |
|---|---|---|
| `zsh/zshrc` | `~/.zshrc` | Shared by every machine. No hard-coded user paths; tools that aren't installed are skipped. |
| `atuin/` | `~/.config/atuin` | Shell history sync |
| `fish/`, `nushell/` | `~/.config/…` | Alternate shells |
| `ghostty/` | `~/.config/ghostty` | Terminal |
| `helix/`, `nvim/` | `~/.config/…` | Editors |
| `oh-my-posh/` | `~/.config/oh-my-posh` | Prompt theme (`my-tokyo`) used by zshrc |
| `starship/` | `~/.config/starship` | Alternate prompt |
| `superfile/` | `~/.config/superfile` | File manager |
| `groff/` | via `GROFF_TMAC_PATH` | Typesetting for long-form writing. See [`groff/README.md`](groff/README.md) |
| `Brewfile` | — | Everything the configs expect (macOS) |
| `gh/` | **not linked** | `hosts.yml` holds a login token and is gitignored. Run `gh auth login` per machine. |
| `raycast/` | **not linked** | Raycast-managed app state. Use Raycast's own sync/export. |
| `nvim-lazyvim-backup/` | **not linked** | Old LazyVim config, kept for reference |

## Day to day

- **Change a config:** edit it where it lives (e.g. `~/.config/ghostty/config`). That's the repo file. Commit and push from `~/code/dotfiles`.
- **Get changes on another laptop:** `cd ~/code/dotfiles && git pull`. Symlinked configs update immediately. Open a new shell for zsh changes.
- **Add a new tool's config:** move its folder into the repo, add a `"name|$HOME/.config/name"` line to `LINKS` in `bootstrap.sh`, add the package to `Brewfile`, then run `./bootstrap.sh --no-pkgs`.
- **New tool installed:** add it to `Brewfile` (or run `brew bundle dump --file=- | grep <name>` to get the line).

## Secrets: never in this repo

- `zsh/zshrc` is public. Put tokens, API keys, and per-machine tweaks in **`~/.zshrc.local`**, which zshrc sources last and git never sees.
- The GitHub token is read from `gh`'s keychain at shell startup (`gh auth token`), not stored in the file.
- Machine-local auth files go in `.gitignore` (see `gh/hosts.yml`).
- Before committing, run a quick check: `git diff --cached | grep -iE 'token|secret|api[_-]?key|password|ghp_|sk-'`

## Writing with groff

`md2pdf essay.md` turns Markdown into a typeset PDF (pandoc → `groff -ms` + `groff/tmac/personal.tmac`).
Keep your writing in Markdown and treat the PDF as the output. Details: [`groff/README.md`](groff/README.md).

## Omarchy on M2 (Asahi): Qt 6.12 shell color fix

**Machine:** `m2omarchy` (user `mps`). Omarchy runs from the git checkout at `~/.local/share/omarchy` (repo `omacom/omarchy-mac`, branch `quattro`).

### The problem

Qt 6.12 (installed 2026-10-12) adds a built-in QtQuick `Color` object that shadows Omarchy's own `Color` palette singleton (`qs.Commons`). Every shell surface (bar, Super+Space launcher, menus, tooltips, notifications, lock screen) reads its colors from that palette, so they all render black/invisible. The journal fills with:

```
TypeError: Cannot read property 'border' of undefined
Unable to assign [undefined] to QColor
```

- Upstream bug: [omacom/omarchy#14560](https://github.com/omacom/omarchy/issues/14560), fixed in [omacom/omarchy#14553](https://github.com/omacom/omarchy/pull/14553) (uses `Commons.Color`)
- Mac fork tracking: [omacom/omarchy-mac#709](https://github.com/omacom/omarchy-mac/issues/709) (our workaround is posted there); fix PRs #710 / #723 pending

### The local patch (applied 2026-10-15)

Rename the singleton to `ThemeColor` so it can't collide with Qt's `Color` (touches 55 files under `shell/`):

```
cd ~/.local/share/omarchy/shell && grep -rIl '\bColor\.[a-z]' . --include=*.qml --include=*.js | xargs sed -i -E 's/\bColor\.([a-z])/ThemeColor.\1/g; s/ThemeColor\.qml/Color.qml/g' && sed -i 's/^singleton Color 1.0/singleton ThemeColor 1.0/' Commons/qmldir && omarchy-restart-shell
```

### Updating safely while the patch is in place

`omarchy-update` runs `git pull --ff-only` on the checkout. With the patch applied, that either fails ("local changes would be overwritten") or pulls in new shell files that still use bare `Color` and render black.

So **don't run plain `omarchy-update`**. Run this one line instead. It reverts the patch, updates, then re-applies the patch only if the official fix hasn't landed yet:

```
cd ~/.local/share/omarchy && git checkout -- shell && omarchy-update && (grep -q "Commons.Color" shell/plugins/bar/Bar.qml && echo "Official fix is in, no patch needed" || (cd shell && grep -rIl '\bColor\.[a-z]' . --include=*.qml --include=*.js | xargs sed -i -E 's/\bColor\.([a-z])/ThemeColor.\1/g; s/ThemeColor\.qml/Color.qml/g' && sed -i 's/^singleton Color 1.0/singleton ThemeColor 1.0/' Commons/qmldir && omarchy-restart-shell && echo "Patch re-applied"))
```

Once it prints **"Official fix is in, no patch needed"**, plain `omarchy-update` is safe again and this section can be retired.

### Undo the patch

```
cd ~/.local/share/omarchy && git checkout -- shell && omarchy-restart-shell
```

### Other loose ends on this machine

- Two Omarchy installs: the `omarchy 4.0.3` package at `/usr/share/omarchy` (also has the bug) and the git checkout the session actually uses.
- SSH was opened for remote debugging. Close it with `sudo ufw delete allow 22/tcp`.
