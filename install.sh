#!/bin/bash
# Rosary tools for Omarchy — the optional companion to the Rosary theme.
#
# The theme repository is only colours, wallpapers and images. This repository
# holds everything that runs: the daily mystery rotation, the systemd timer,
# the Omarchy hooks, the XCursor theme, the terminal rice and the artwork
# builders. Installing the theme from the Omarchy theme site runs none of it.
#
#   ./install.sh                 theme (if needed), cursors, rice, daily rotation
#   ./install.sh --all           ...plus the boot splash (asks for sudo)
#   ./install.sh --no-cursors    keep your present mouse cursor
#   ./install.sh --no-rotate     no daily timer or hooks
#   ./install.sh --no-rice       leave your prompt, fastfetch and lazygit alone
#   ./install.sh --plymouth      repaint the boot splash (asks for sudo)
#   ./install.sh --uninstall     remove the tools and the theme
#   ./install.sh --uninstall --keep-theme
#                                remove only the tools, keep the theme
set -euo pipefail

THEME=rosary
TITLE="Rosary"
CURSOR=Rosary
SRC="$(cd "$(dirname "$0")" && pwd)"
THEME_REPO=${ROSARY_THEME_REPO:-https://github.com/whelanh/omarchy-rosary-theme.git}
THEMES_DIR="$HOME/.config/omarchy/themes"
THEME_DIR=${ROSARY_THEME_DIR:-$THEMES_DIR/$THEME}
CURSOR_DIR="$HOME/.local/share/icons/$CURSOR"
BIN="$HOME/.local/bin/rosary-daily"
UNIT_DIR="$HOME/.config/systemd/user"
HOOK_DIR="$HOME/.config/omarchy/hooks"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/rosary"
USER_BG="$HOME/.config/omarchy/backgrounds/$THEME"
CURRENT_NAME="$HOME/.local/state/omarchy/current/theme.name"

cursors=1 rotate=1 rice=1 plymouth=0 uninstall=0 keep_theme=0
for arg in "$@"; do
  case "$arg" in
  --all) plymouth=1 ;;
  --plymouth | --boot) plymouth=1 ;;
  --no-cursors) cursors=0 ;;
  --no-rotate) rotate=0 ;;
  --no-rice) rice=0 ;;
  --uninstall) uninstall=1 ;;
  --keep-theme) keep_theme=1 ;;
  --yes | -y) : ;;
  -h | --help)
    sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  *)
    echo "unknown option: $arg" >&2
    exit 1
    ;;
  esac
done

command -v omarchy >/dev/null || { echo "This needs Omarchy (https://omarchy.org)." >&2; exit 1; }
command -v git >/dev/null || { echo "This needs git." >&2; exit 1; }

current_theme() { cat "$CURRENT_NAME" 2>/dev/null || true; }

disable_rotation() {
  systemctl --user disable --now rosary-daily.timer >/dev/null 2>&1 || true
  rm -f "$UNIT_DIR/rosary-daily.timer" "$UNIT_DIR/rosary-daily.service"
}

remove_hooks() {
  local path
  rm -f "$HOOK_DIR/theme-set.d/rosary.hook" "$HOOK_DIR/post-boot.d/rosary.hook"
  # Older installers copied the hooks under generic names. Remove one only when
  # it is still ours, so another theme's hook is left alone.
  for path in "$HOOK_DIR/theme-set.d/theme-set.hook" "$HOOK_DIR/post-boot.d/post-boot.hook"; do
    if [[ -f $path ]] && grep -q 'rosary-daily' "$path" 2>/dev/null; then
      rm -f "$path"
    fi
  done
}

remove_rice_extras() {
  local file
  for file in fastfetch.jsonc fastfetch-logo.txt lazygit.yml login.wav shell.sh starship.toml; do
    rm -f "$THEME_DIR/extras/$file"
  done
}

remove_extras() {
  remove_rice_extras
  rm -f "$THEME_DIR/extras/cursor"
  rmdir "$THEME_DIR/extras" 2>/dev/null || true
}

if ((uninstall)); then
  if ((!keep_theme)) && [[ $(current_theme) == "$THEME" ]]; then
    echo "$TITLE is the active theme. Switch away first (omarchy theme set <name>), then run --uninstall." >&2
    echo "To remove only the tools and keep the theme, add --keep-theme." >&2
    exit 1
  fi

  disable_rotation
  remove_hooks
  rm -f "$BIN"
  rm -rf "$CURSOR_DIR" "$STATE" "$USER_BG"
  remove_extras
  systemctl --user daemon-reload >/dev/null 2>&1 || true

  if ((!keep_theme)); then
    if [[ -d $THEME_DIR && ! -L $THEME_DIR ]]; then
      rm -rf "$THEME_DIR"
    elif [[ -L $THEME_DIR ]]; then
      rm -f "$THEME_DIR"
    fi
  fi

  if command -v living-themes >/dev/null 2>&1; then
    living-themes apply "$(current_theme)" >/dev/null 2>&1 || true
  fi
  echo "Removed $TITLE tools${keep_theme:+ (kept the theme)}."
  if ((plymouth)); then
    echo "The boot splash is Omarchy's own; repaint it from another theme with"
    echo "  omarchy-plymouth-set-by-theme <theme>"
  fi
  exit 0
fi

echo "✝ Installing $TITLE tools"

# --- theme ------------------------------------------------------------------
# Install or update the visual theme through Omarchy, so the folder is a normal
# theme clone that `omarchy theme update` can pull. Nothing from this tools
# repository is put inside the theme repository; the optional extras are
# copied into its extras/ folder, which Living Themes reads.
if [[ -d $THEME_DIR/.git ]]; then
  echo "✝ Updating the $TITLE theme"
  git -C "$THEME_DIR" pull --ff-only ||
    echo "warning: could not fast-forward the theme; using what is checked out." >&2
elif [[ -e $THEME_DIR ]]; then
  echo "✝ Using the theme already at $THEME_DIR"
else
  echo "✝ Installing the $TITLE theme"
  omarchy theme install "$THEME_REPO"
fi

if [[ ! -d $THEME_DIR/backgrounds ]]; then
  echo "Expected the theme at $THEME_DIR, with its backgrounds/ folder." >&2
  exit 1
fi

count=$(find "$THEME_DIR/backgrounds" -maxdepth 1 -type f -name '*-[0-9][0-9]-*.jpg' 2>/dev/null | wc -l)
if ((count != 20)); then
  echo "Expected 20 paintings in $THEME_DIR/backgrounds, found $count." >&2
  echo "Reinstall the theme: omarchy theme install $THEME_REPO" >&2
  exit 1
fi

# --- optional terminal rice and login chime ---------------------------------
if ((rice)); then
  echo "✝ Copying the optional rice into the theme package"
  mkdir -p "$THEME_DIR/extras"
  cp -a "$SRC/extras/." "$THEME_DIR/extras/"
else
  remove_rice_extras
fi

if ((!cursors)); then
  # Living Themes applies extras/cursor on every theme change, so take it out
  # when the user wants to keep their own cursor.
  rm -f "$THEME_DIR/extras/cursor"
fi

# --- cursors -----------------------------------------------------------------
if ((cursors)); then
  if [[ -d $THEME_DIR/cursors/$CURSOR ]]; then
    echo "✝ Installing the $CURSOR crucifix cursors"
    mkdir -p "$(dirname "$CURSOR_DIR")"
    rm -rf "$CURSOR_DIR"
    # A real directory, not a symlink: cursor pickers find themes with
    # `find -type d`, which skips symlinks.
    cp -a "$THEME_DIR/cursors/$CURSOR" "$CURSOR_DIR"
  else
    echo "warning: the theme has no cursors/$CURSOR; skipping the cursor." >&2
  fi
fi

# --- daily rotation ----------------------------------------------------------
mkdir -p "$(dirname "$BIN")" "$UNIT_DIR"
install -m 755 "$SRC/bin/rosary-daily" "$BIN"

if ((rotate)); then
  echo "✝ Installing the daily mystery timer"
  install -m 644 "$SRC/systemd/rosary-daily.service" "$UNIT_DIR/rosary-daily.service"
  install -m 644 "$SRC/systemd/rosary-daily.timer" "$UNIT_DIR/rosary-daily.timer"

  mkdir -p "$HOOK_DIR/theme-set.d" "$HOOK_DIR/post-boot.d"
  remove_hooks
  install -m 755 "$SRC/hooks/theme-set.hook" "$HOOK_DIR/theme-set.d/rosary.hook"
  install -m 755 "$SRC/hooks/post-boot.hook" "$HOOK_DIR/post-boot.d/rosary.hook"

  systemctl --user daemon-reload >/dev/null 2>&1 || true
  systemctl --user enable --now rosary-daily.timer >/dev/null 2>&1 || true
else
  disable_rotation
  remove_hooks
  systemctl --user daemon-reload >/dev/null 2>&1 || true
fi

# --- apply -------------------------------------------------------------------
# Living Themes applies prompt, fastfetch, lazygit, eza/fzf, cursor and chime
# from the theme's extras/ folder. Without it, at least set the cursor here.
if command -v living-themes >/dev/null 2>&1; then
  living-themes apply "$THEME" >/dev/null 2>&1 || true
elif ((cursors)); then
  gsettings set org.gnome.desktop.interface cursor-theme "$CURSOR" >/dev/null 2>&1 || true
  hyprctl setcursor "$CURSOR" "${XCURSOR_SIZE:-24}" >/dev/null 2>&1 || true
  echo "  note: Living Themes is not installed, so the prompt, fastfetch, lazygit and"
  echo "        fzf/eza extras are not applied. Install Living Themes to use them."
fi

echo "✝ Switching to $TITLE"
omarchy theme set "$THEME"
"$BIN" --force

if ((plymouth)); then
  echo "✝ Repainting the boot splash (sudo)"
  if command -v omarchy-plymouth-set-by-theme >/dev/null 2>&1; then
    omarchy-plymouth-set-by-theme "$THEME"
  else
    echo "warning: omarchy-plymouth-set-by-theme is not on this Omarchy version." >&2
    echo "         Set the splash from Appearance > Style > Theme when it is available." >&2
  fi
fi

cat <<DONE

✝ Done. Today is $(date +%A): $("$BIN" --print-set), $("$BIN" --status | sed -n 's/.*mystery set: *//p').
  rosary-daily --status          what is showing, and which set is in place
  rosary-daily --force           set today's first painting now
  rosary-daily --tick            advance one painting
  omarchy theme update           pull the theme when it changes upstream
  git -C "$SRC" pull && ./install.sh   update the tools
DONE
