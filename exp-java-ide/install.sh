#!/usr/bin/env bash
# Installs or updates JeDev (command: exp-java-ide) for the current user (no sudo):
#   curl -fsSL https://prasenjithiwale.github.io/edge-notes-apt/exp-java-ide/install.sh | bash
# Remove it again:
#   curl -fsSL https://prasenjithiwale.github.io/edge-notes-apt/exp-java-ide/install.sh | bash -s -- --uninstall
#
# Puts the IDE in ~/.local/opt/exp-java-ide/<version> (the two newest versions are kept),
# a launcher in ~/.local/bin/exp-java-ide and a menu entry. The launcher writes a log to
# ~/.local/state/exp-java-ide/ide.log (the previous run's log is ide.log.1).
set -euo pipefail

BASE="${EXP_JAVA_IDE_BASE:-https://prasenjithiwale.github.io/edge-notes-apt/exp-java-ide}"
OPT="$HOME/.local/opt/exp-java-ide"
BIN="$HOME/.local/bin/exp-java-ide"
APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
# The windows' Linux app id is `jedev` (ide_ui::APP_ID): the entry must be named after it.
DESKTOP="$APPS/jedev.desktop"
OLD_DESKTOP="$APPS/exp-java-ide.desktop"
ICONS="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/exp-java-ide"

say() { printf '%s\n' "$*"; }
fail() { printf 'install.sh: %s\n' "$*" >&2; exit 1; }

if [[ "${1:-}" == "--uninstall" ]]; then
  rm -rf "$OPT" "$BIN" "$DESKTOP" "$OLD_DESKTOP"
  rm -f "$ICONS"/*/apps/jedev.png "$ICONS"/scalable/apps/jedev.svg
  say "Removed JeDev. Logs and settings were kept: $STATE, ~/.config and ~/.cache entries named exp-java-ide."
  exit 0
fi

[[ "$(uname -s)" == "Linux" ]] || fail "this installer is for Linux."
[[ "$(uname -m)" == "x86_64" ]] || fail "only x86_64 builds are published (this machine is $(uname -m))."
for tool in curl tar sha256sum; do
  command -v "$tool" >/dev/null || fail "needs $tool."
done

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# A cache-busting query: GitHub Pages may serve a stale LATEST for a few minutes after a publish.
version="$(curl -fsSL "$BASE/LATEST?t=$(date +%s)" | tr -d '[:space:]')"
[[ -n "$version" ]] || fail "could not read the latest version from $BASE/LATEST."
file="exp-java-ide-${version}-linux-x86_64.tar.gz"

if [[ -x "$OPT/$version/java-ide" ]]; then
  say "JeDev $version is already installed."
else
  say "Downloading JeDev $version..."
  curl -fSL --progress-bar "$BASE/$file" -o "$tmp/$file"
  curl -fsSL "$BASE/SHA256SUMS?t=$(date +%s)" -o "$tmp/SHA256SUMS"
  (cd "$tmp" && grep " $file\$" SHA256SUMS | sha256sum -c --quiet -) \
    || fail "checksum of $file does not match SHA256SUMS; nothing was installed."
  mkdir -p "$OPT/$version"
  tar -xzf "$tmp/$file" -C "$OPT/$version" --strip-components=1
fi
echo "$version" > "$OPT/$version/VERSION"
ln -sfn "$OPT/$version" "$OPT/current"

# Keep the current and the previous version.
mapfile -t old < <(ls -1t "$OPT" | grep -v '^current$' | tail -n +3)
for dir in "${old[@]}"; do rm -rf "${OPT:?}/$dir"; done

mkdir -p "$(dirname "$BIN")"
cat > "$BIN" <<'LAUNCHER'
#!/usr/bin/env bash
# JeDev launcher: logs every run (all output, how it ended) for bug reports.
# The last three runs: ide.log (newest), ide.log.1, ide.log.2.
state="${XDG_STATE_HOME:-$HOME/.local/state}/exp-java-ide"
app="$HOME/.local/opt/exp-java-ide/current"
mkdir -p "$state"
log="$state/ide.log"
[[ -f "$log.1" ]] && mv -f "$log.1" "$log.2"
[[ -f "$log" ]] && mv -f "$log" "$log.1"
export RUST_LOG="${RUST_LOG:-info}" RUST_BACKTRACE="${RUST_BACKTRACE:-1}"
{
  echo "=== $(date '+%F %T %z') JeDev $(cat "$app/VERSION" 2>/dev/null) args: $*"
  echo "system: $(uname -srm); $(. /etc/os-release 2>/dev/null && echo "$PRETTY_NAME")"
  echo "session: ${XDG_SESSION_TYPE:-?} DISPLAY=${DISPLAY:-} WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-} desktop=${XDG_CURRENT_DESKTOP:-?}"
  command -v lspci >/dev/null && lspci 2>/dev/null | grep -iE 'vga|3d|display' | sed 's/^/gpu: /'
  echo "java on PATH: $(command -v java || echo none); JAVA_HOME=${JAVA_HOME:-}"
} >> "$log"
"$app/java-ide" "$@" 2>&1 | tee -a "$log"
status=${PIPESTATUS[0]}
if (( status > 128 )); then
  ended="killed by signal $(kill -l $((status - 128)) 2>/dev/null || echo $((status - 128)))"
else
  ended="exit status $status"
fi
echo "=== $(date '+%F %T %z') ended: $ended" >> "$log"
if (( status != 0 )) && command -v notify-send >/dev/null; then
  notify-send "JeDev stopped ($ended)" "Log: $log" 2>/dev/null || true
fi
exit "$status"
LAUNCHER
chmod 755 "$BIN"

# The icon (builds from 2026-12-07 on carry it), named after the app id like the menu entry.
if [[ -d "$OPT/current/icons" ]]; then
  for dir in "$OPT/current/icons"/*/; do
    size="$(basename "$dir")"
    for icon in "$dir"jedev.*; do
      [[ -f "$icon" ]] && install -D -m 644 "$icon" "$ICONS/$size/apps/$(basename "$icon")"
    done
  done
  command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -q -t "$ICONS" 2>/dev/null || true
fi

mkdir -p "$(dirname "$DESKTOP")"
rm -f "$OLD_DESKTOP"
cat > "$DESKTOP" <<DESKTOPFILE
[Desktop Entry]
Type=Application
Name=JeDev
GenericName=Java IDE
Comment=Java IDE (experimental build)
StartupWMClass=jedev
Icon=jedev
Exec=$BIN %f
Terminal=false
Categories=Development;IDE;
DESKTOPFILE
command -v update-desktop-database >/dev/null && update-desktop-database -q "$(dirname "$DESKTOP")" || true

say "Installed JeDev $version."
say "  Start:   exp-java-ide /path/to/project   (or from the app menu)"
say "  Update:  run this installer again"
say "  Log:     $STATE/ide.log"
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) say "  Note:    ~/.local/bin is not on your PATH; add it, or start it from the app menu." ;;
esac

missing="$(ldd "$OPT/current/java-ide" 2>/dev/null | grep 'not found' || true)"
if [[ -n "$missing" ]]; then
  say ""
  say "Some system libraries are missing:"
  say "$missing"
  say "On Debian/Ubuntu: sudo apt install libxkbcommon-x11-0 libvulkan1 mesa-vulkan-drivers libfontconfig1 libasound2"
fi
command -v java >/dev/null || say "  Note:    no 'java' on PATH; your projects need a JDK 21 (e.g. sudo apt install openjdk-21-jdk)."
