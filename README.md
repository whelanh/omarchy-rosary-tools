# Rosary tools for Omarchy

Optional companion to the [Rosary theme](https://github.com/whelanh/omarchy-rosary-theme).
The theme repository is only colours, wallpapers and images. This repository
holds everything that runs:

- the daily mystery rotation (`rosary-daily`)
- the systemd user timer and the Omarchy `theme-set` / `post-boot` hooks
- the crucifix XCursor theme
- the terminal rice (Starship, fastfetch, lazygit, eza/fzf) and login chime
- the build scripts for the wallpapers, badge, cursors and chime, with the
  original scans they read from

None of this is installed by Omarchy when you install the theme from
[omarchy.org/themes](https://omarchy.org/themes/). It is entirely optional.

## Install

Requires an up-to-date Omarchy with the Quickshell shell. The installer puts
the theme in place through Omarchy if it is not there already, then adds the
tools.

```sh
git clone https://github.com/whelanh/omarchy-rosary-tools.git
cd omarchy-rosary-tools
./install.sh                 # theme (if needed), cursors, rice, daily rotation
./install.sh --all           # ...plus the boot splash (sudo)
```

Other flags:

```sh
./install.sh --no-cursors    # keep your present cursor
./install.sh --no-rotate     # no daily timer or hooks
./install.sh --no-rice       # leave prompt, fastfetch and lazygit alone
./install.sh --plymouth      # also repaint Omarchy's boot splash (sudo)
./install.sh --uninstall     # switch away first; removes tools and theme
./install.sh --uninstall --keep-theme
                             # remove only the tools, keep the theme
```

The installer copies `extras/` into the theme's own `extras/` folder, which is
where [Living Themes](https://github.com/prostratepossum/omarchy-living-themes)
looks. If Living Themes is installed, the cursor, prompt, fastfetch, lazygit,
eza/fzf colours and login chime follow `omarchy theme set`. If it is not, the
theme and wallpapers still work and the rice stays in the theme folder's
`extras/` for you to copy.

## The daily rotation

The traditional weekday order is used:

| Day | Mysteries |
| --- | --- |
| Sunday | Glorious |
| Monday | Joyful |
| Tuesday | Sorrowful |
| Wednesday | Glorious |
| Thursday | Luminous |
| Friday | Sorrowful |
| Saturday | Joyful |

`rosary-daily` copies the five paintings of the day from the theme's
`backgrounds/` folder into `~/.config/omarchy/backgrounds/rosary/` and sets one
as the wallpaper. Keeping them out of the theme folder means a theme update
never touches them. A systemd user timer checks every fifteen minutes, so the
set changes shortly after midnight even if the machine stays on. If you use the
`dizziee.auto-wallpaper` plugin, it keeps cycling through those five; otherwise
`rosary-daily` advances through them itself every 30 minutes. The installer
also adds an Omarchy `theme-set` hook and a `post-boot` hook, so switching back
to Rosary or rebooting always lands on the right set.

```sh
rosary-daily --status      # today's set, what is on screen
rosary-daily --force       # recopy the set and show its first painting
rosary-daily --tick        # move to the next painting now
rosary-daily --print-set   # joyful | sorrowful | glorious | luminous
```

## The theme itself

The visual theme lives in a separate repository:

<https://github.com/whelanh/omarchy-rosary-theme>

It contains `colors.toml`, `btop.theme`, `icons.theme`, `chromium.theme`, all
twenty wallpapers in `backgrounds/`, the XCursor files in `cursors/`, the
lock-screen and Plymouth badge `unlock.png`, and the preview images. Install it
from Omarchy's theme picker or with:

```sh
omarchy theme install https://github.com/whelanh/omarchy-rosary-theme
omarchy theme set rosary
```

## Rebuilding the artwork

The originals live in `art/originals/`. The generated files are checked into the
theme repository, so you only need this when you change the framing or the
paintings. Keep the theme checkout next to this one (or set
`ROSARY_THEME_DIR` to its path).

```sh
./scripts/build-wallpapers.py                       # 3440×1440 plates + preview.png
./scripts/build-wallpapers.py --width 2560 --height 1080
./scripts/build-emblem.py                # unlock.png + fastfetch logo
./cursors/build.py --install             # rebuild + install the XCursor theme
./scripts/make-chime.py                  # regenerate extras/login.wav
```

`build-wallpapers.py` needs Python with Pillow and numpy. `build-emblem.py` and
`cursors/build.py` also need `rsvg-convert`; `make-chime.py` needs `numpy` and
`ffmpeg`.

## Uninstall

```sh
omarchy theme set moonlit-hearth      # or any other theme
./install.sh --uninstall
```

This disables the timer, removes the hooks, script, cursor, generated
wallpapers and theme folder, and hands the prompt, fastfetch, lazygit and cursor
back to Living Themes. Add `--keep-theme` to remove only the tools. It does not
undo the boot splash; that is Omarchy's standard splash, so repaint it from
another theme with `omarchy-plymouth-set-by-theme <theme>` if you changed it.

## License and credits

Code, cursor drawings, badge and chime edits: MIT (see [`LICENSE`](LICENSE)).
The login chime is a trim of **G20-12-Mission Bells** by **craigsmith**,
released under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).

The paintings in `art/originals/` and the adapted wallpapers in the theme's
`backgrounds/` come from **The Free Catholic Gallery** at
[sdcason.com](https://sdcason.com/) by **Shalone Cason**, licensed
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), except
*Christ among the Doctors*, which is from The Metropolitan Museum of Art's
open-access collection. Attribution, per-image source links and the changes
made are in [`CREDITS.md`](CREDITS.md). The underlying works are public domain.

## Companion plugin

For the daily readings, the Catechism, prayers, the Liturgy of the Hours and the
saint of the day, see **[Catholic Reference](https://github.com/whelanh/omarchy-catholic-reference)**,
a Chi-Rho bar widget listed on the official Omarchy plugin site:
<https://plugins.omarchy.org/plugin.html?id=io.github.whelanh.catholic-reference>.
