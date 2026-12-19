# Replication guide
---
## Dependencies
### Pacman
```bash
sudo pacman -S emacs-wayland git adobe-source-code-pro-fonts tinymist \
  texlive-xetex texlive-latexrecommended texlive-latexextra \
  texlive-fontsrecommended texlive-plaingeneric texlive-binextra \
  graphviz
yay -S powershell-bin
```
Reload the font cache with `fc-cache -fv`.

The TeX packages are needed by Org's LaTeX/Beamer export:

- `texlive-xetex` — `xelatex` and its format
- `texlive-latexrecommended` — Beamer (`beamer.cls`, Madrid theme)
- `texlive-latexextra` — `capt-of.sty`, `wrapfig.sty`, and the metropolis theme
- `texlive-fontsrecommended` — fonts used by the Beamer themes
- `texlive-plaingeneric` — `ulem.sty`
- `texlive-binextra` — `latexmk`

Verify with:
```bash
xelatex --version
kpsewhich --engine=xetex -format=fmt xelatex.fmt
kpsewhich beamer.cls
kpsewhich ulem.sty
latexmk -v
```

## Backup
---
```bash
mv ~/.emacs.d ~/.emacs.d.bak 2>/dev/null
mv ~/.spacemacs ~/.spacemacs.bak 2>/dev/null
```
## Clone spacemacs and dotfiles
```bash
git clone https://github.com/syl20bnr/spacemacs ~/.emacs.d
git clone https://github.com/Flaxtrux/dotfiles.git ~/dotfiles
```
---
## Apply the theme
```bash
mkdir -p ~/.emacs.d/private/themes
cp ~/dotfiles/Emacs/black-and-white/black-and-white-theme.el ~/.emacs.d/private/themes/
```
Launch Emacs and let spacemacs install, after that copy the .spacemacs file into place.
```bash
cp ~/dotfiles/Emacs/black-and-white/.spacemacs ~/.spacemacs
```
## Org files
The repo ships a starter Org tree in `Emacs/black-and-white/org/`. On a
fresh machine:

```bash
cp -r ~/dotfiles/Emacs/black-and-white/org ~/org
mkdir -p ~/org/presentations/build
```

If `~/org` already exists, back it up first:

```bash
mv ~/org ~/org.bak
```

`autoinstall.sh` does this automatically and moves an existing `~/org` to a
timestamped `~/org.bak.*` before copying the starter tree.

## Org mode + Beamer
The included `.spacemacs` sets `org-directory` to `~/org/` and builds the
agenda from `~/org/agenda.org` and `~/org/notes.org`. The starter tree above
provides both files.

Beamer presentations export with `C-c C-e l O` (`C-c C-e l P` exports
without opening). Generated `.tex`, `.pdf`, and auxiliary files are kept in
the presentation's `build/` directory via `#+EXPORT_FILE_NAME`; build
artifacts are not tracked in the repo.

Launch and use! If the icons look broken, run `M-x all-the-icons-install-fonts`.

