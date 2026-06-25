#!/bin/bash
set -euo pipefail

export FL_PATH="$HOME/.local/share/fl-studio"
export WINEPREFIX="$FL_PATH/prefix"
export WINEARCH=win64
export WINEDLLOVERRIDES="mscoree=d"

STABLE_REDIRECT_URL="https://support.image-line.com/redirect/flstudio_win_installer"
STABLE_INSTALLER_NAME="flstudio_win64_installer.exe"
STABLE_INSTALLER_PATH="$FL_PATH/downloads/$STABLE_INSTALLER_NAME"
LAUNCHER_STORAGE_PATH="$FL_PATH/fl-studio"
LOCAL_BIN_PATH="$HOME/.local/bin/fl-studio"
CONFIG_PATH="$HOME/.config/fl-studio-rc"
MSGOTHIC_URL="https://raw.githubusercontent.com/FSKiller/Microsoft-Fonts/main/msgothic.ttc"
MSGOTHIC_PATH="$FL_PATH/downloads/msgothic.ttc"

warn_missing_pkg() {
  local pkg="$1"
  local note="$2"
  echo "Warning: package '$pkg' not detected. $note" >&2
}

detect_distro() {
  if [ -r /etc/os-release ]; then
    . /etc/os-release
    DISTRO_ID="${ID:-unknown}"
    DISTRO_LIKE="${ID_LIKE:-}"
    DISTRO_PRETTY="${PRETTY_NAME:-$DISTRO_ID}"
  else
    DISTRO_ID="unknown"
    DISTRO_LIKE=""
    DISTRO_PRETTY="unknown Linux"
  fi
}

print_dependency_help() {
  local missing="$1"
  echo "Detected distro: ${DISTRO_PRETTY:-unknown Linux}" >&2
  case "${DISTRO_ID:-unknown}:${DISTRO_LIKE:-}" in
    arch:*|cachyos:*|endeavouros:*|manjaro:*|garuda:*|*:*arch*)
      echo "Install required packages with:" >&2
      echo "  sudo pacman -S wine-staging wget pv winetricks" >&2
      ;;
    ubuntu:*|linuxmint:*|pop:*|zorin:*|elementary:*|neon:*|*:*ubuntu*|debian:*|*:*debian*)
      echo "Install base tools with:" >&2
      echo "  sudo apt update" >&2
      echo "  sudo apt install wget pv" >&2
      echo "Wine Staging may require the WineHQ repository on Debian/Ubuntu systems." >&2
      echo "Common install command after adding the repository:" >&2
      echo "  sudo apt install --install-recommends winehq-staging" >&2
      ;;
    fedora:*|nobara:*|*:*fedora*)
      echo "Install base tools with:" >&2
      echo "  sudo dnf install wget pv" >&2
      echo "Wine Staging may require enabling an external repository depending on your setup." >&2
      ;;
    opensuse*:*|*:*suse*)
      echo "Install base tools with:" >&2
      echo "  sudo zypper install wget pv" >&2
      echo "Wine Staging may require adding the Wine repository first." >&2
      ;;
    *)
      echo "Please install these packages before running this script: wine-staging, wget, pv, winetricks" >&2
      ;;
  esac
  [ -n "$missing" ] && echo "Missing dependency: $missing" >&2
}

choose_audio_driver() {
  echo ""
  echo "Choose the recommended FL Studio audio mode:"
  echo " 1) PipeWire / PulseAudio (recommended for most users)"
  echo " 2) JACK / PipeWire-JACK (recommended for lower-latency studio workflows)"
  echo " 3) ALSA (fallback / advanced)"
  echo ""
  read -r -p "Selection [1-3, default 1]: " AUDIO_CHOICE
  case "$AUDIO_CHOICE" in
    2) AUDIO_MODE="jack"; AUDIO_LABEL="JACK / PipeWire-JACK" ;;
    3) AUDIO_MODE="alsa"; AUDIO_LABEL="ALSA" ;;
    *) AUDIO_MODE="pulse"; AUDIO_LABEL="PipeWire / PulseAudio" ;;
  esac
  echo "Selected audio mode: $AUDIO_LABEL"
}

write_config() {
  mkdir -p "$HOME/.config"
  cat > "$CONFIG_PATH" <<EOF2
[Wine]
WINEPREFIX=$WINEPREFIX
WINEARCH=$WINEARCH
AUDIO_MODE=${AUDIO_MODE:-pulse}
AUDIO_LABEL=${AUDIO_LABEL:-PipeWire / PulseAudio}
STABLE_REDIRECT_URL=$STABLE_REDIRECT_URL
STABLE_INSTALLER_PATH=$STABLE_INSTALLER_PATH
FL_PATH=$FL_PATH
EOF2
  echo "Wrote config: $CONFIG_PATH"
}

install_launcher() {
  mkdir -p "$FL_PATH" "$HOME/.local/bin"
  cat > "$LAUNCHER_STORAGE_PATH" <<'EOF2'
#!/bin/bash
set -euo pipefail

CONFIG_PATH="$HOME/.config/fl-studio-rc"
if [ ! -f "$CONFIG_PATH" ]; then
  echo "fl-studio-rc not found. Please run fls-installer.sh first." >&2
  exit 1
fi

. "$CONFIG_PATH" 2>/dev/null || true
export FL_PATH="${FL_PATH:-$HOME/.local/share/fl-studio}"
export WINEPREFIX="${WINEPREFIX:-$FL_PATH/prefix}"
export WINEARCH="${WINEARCH:-win64}"
export WINEDLLOVERRIDES="mscoree=d"

if [ -z "${WINEPREFIX:-}" ]; then
  echo "WINEPREFIX not set in $CONFIG_PATH" >&2
  exit 1
fi

CANDIDATES=(
  "$WINEPREFIX/drive_c/Program Files/Image-Line/FL Studio 2025/FL64.exe"
  "$WINEPREFIX/drive_c/Program Files/Image-Line/FL Studio 21/FL64.exe"
  "$WINEPREFIX/drive_c/Program Files/Image-Line/FL Studio/FL64.exe"
  "$WINEPREFIX/drive_c/Program Files (x86)/Image-Line/FL Studio/FL.exe"
)

TARGET_EXE=""
for exe in "${CANDIDATES[@]}"; do
  if [ -f "$exe" ]; then
    TARGET_EXE="$exe"
    break
  fi
done

if [ -z "$TARGET_EXE" ]; then
  TARGET_EXE=$(find "$WINEPREFIX/drive_c" -type f \( -iname 'FL64.exe' -o -iname 'FL.exe' \) 2>/dev/null | head -n 1 || true)
fi

if [ -z "$TARGET_EXE" ] || [ ! -f "$TARGET_EXE" ]; then
  echo "FL Studio executable not found in $WINEPREFIX" >&2
  exit 1
fi

echo "Starting FL Studio..."
echo "Configured audio mode: ${AUDIO_LABEL:-PipeWire / PulseAudio}"
case "${AUDIO_MODE:-pulse}" in
  jack)
    echo "Tip: ensure PipeWire-JACK or JACK is running before low-latency work."
    ;;
  alsa)
    echo "Tip: ALSA mode is an advanced fallback; configure it inside FL Studio if needed."
    ;;
  *)
    echo "Tip: PipeWire / PulseAudio is the easiest default on modern Linux desktops."
    ;;
esac

cd "$(dirname "$TARGET_EXE")"
exec wine "$TARGET_EXE" "$@"
EOF2
  chmod +x "$LAUNCHER_STORAGE_PATH"
  cp -f "$LAUNCHER_STORAGE_PATH" "$LOCAL_BIN_PATH"
  chmod +x "$LOCAL_BIN_PATH"
  echo "Installed launcher: $LAUNCHER_STORAGE_PATH"
  echo "Installed command: $LOCAL_BIN_PATH"
}

download_font() {
  mkdir -p "$FL_PATH/downloads"
  if [ -f "$MSGOTHIC_PATH" ]; then
    echo "Using existing msgothic.ttc: $MSGOTHIC_PATH"
    return 0
  fi
  echo "Downloading msgothic.ttc..."
  if ! wget --show-progress -O "$MSGOTHIC_PATH" "$MSGOTHIC_URL"; then
    echo "Warning: failed to download msgothic.ttc; continuing without it." >&2
    rm -f "$MSGOTHIC_PATH"
    return 1
  fi
  echo "Downloaded msgothic.ttc to: $MSGOTHIC_PATH"
}

download_installer() {
  mkdir -p "$FL_PATH/downloads"
  if [ -f "$STABLE_INSTALLER_PATH" ]; then
    echo "Existing stable installer found: $STABLE_INSTALLER_PATH"
    return 0
  fi
  echo "Downloading stable FL Studio installer..."
  wget --show-progress -O "$STABLE_INSTALLER_PATH" "$STABLE_REDIRECT_URL"
  echo "Downloaded stable installer to: $STABLE_INSTALLER_PATH"
}

ensure_prefix_ready() {
  if [ ! -d "$WINEPREFIX" ]; then
    echo "Initializing Wine prefix at $WINEPREFIX..."
    wineboot --init
    sleep 5
  fi
}

install_winetricks_deps() {
  local packages=(corefonts allfonts vcrun2022 dotnet48)
  echo "Installing Winetricks components..."
  if ! winetricks -q "${packages[@]}"; then
    echo "Warning: some Winetricks components failed." >&2
    echo "Continuing so you can still launch the installer." >&2
  fi
}

check_common_packages() {
  if command -v pacman >/dev/null 2>&1; then
    pacman -Q wine-staging >/dev/null 2>&1 || warn_missing_pkg "wine-staging" "Install with: sudo pacman -S wine-staging"
    pacman -Q wget >/dev/null 2>&1 || warn_missing_pkg "wget" "Install with: sudo pacman -S wget"
    pacman -Q winetricks >/dev/null 2>&1 || warn_missing_pkg "winetricks" "Install with: sudo pacman -S winetricks"
    pacman -Q lib32-libpulse >/dev/null 2>&1 || warn_missing_pkg "lib32-libpulse" "Install with: sudo pacman -S lib32-libpulse"
    pacman -Q lib32-alsa-plugins >/dev/null 2>&1 || warn_missing_pkg "lib32-alsa-plugins" "Install with: sudo pacman -S lib32-alsa-plugins"
    pacman -Q lib32-openal >/dev/null 2>&1 || warn_missing_pkg "lib32-openal" "Install with: sudo pacman -S lib32-openal"
    pacman -Q pipewire >/dev/null 2>&1 || warn_missing_pkg "pipewire" "Install with: sudo pacman -S pipewire"
    pacman -Q pipewire-jack >/dev/null 2>&1 || warn_missing_pkg "pipewire-jack" "Install with: sudo pacman -S pipewire-jack"
    pacman -Q lib32-pipewire-jack >/dev/null 2>&1 || warn_missing_pkg "lib32-pipewire-jack" "Install with: sudo pacman -S lib32-pipewire-jack"
    pacman -Q jack2 >/dev/null 2>&1 || warn_missing_pkg "jack2" "Install with: sudo pacman -S jack2"
  fi
}

usage() {
  cat <<EOF2
usage: $0 [path-to-flstudio-installer.exe|download|uninstall|help]

Examples:
  $0
  $0 ~/Downloads/flstudio_win64_installer.exe
  $0 download
  $0 uninstall
  $0 help

Stable redirect URL:
$STABLE_REDIRECT_URL
EOF2
}

if [[ "$OSTYPE" != "linux-gnu" ]]; then
  echo "This script is only supported on Linux" >&2
  exit 1
fi

if [ "$#" -gt 1 ]; then
  usage
  exit 1
fi

ARG="${1:-download}"
case "$ARG" in
  help)
    usage
    exit 0
    ;;
  uninstall)
    echo "Removing FL Studio prefix, launcher, and config..."
    rm -rf "$FL_PATH"
    rm -f "$CONFIG_PATH" "$LOCAL_BIN_PATH"
    echo "Done."
    exit 0
    ;;
esac

detect_distro

for dep in wine winetricks wget; do
  if ! command -v "$dep" >/dev/null 2>&1; then
    echo "Missing dependency: $dep" >&2
    print_dependency_help "$dep"
    exit 1
  fi
done

mkdir -p "$FL_PATH" "$HOME/.config" "$HOME/.local/bin"
choose_audio_driver
write_config
ensure_prefix_ready
winecfg -v win10 || true
install_winetricks_deps
check_common_packages

download_font || true
FONT_TARGET="$WINEPREFIX/drive_c/windows/Fonts/msgothic.ttc"
if [ -f "$MSGOTHIC_PATH" ]; then
  mkdir -p "$(dirname "$FONT_TARGET")"
  cp -f "$MSGOTHIC_PATH" "$FONT_TARGET"
  echo "Installed msgothic.ttc into the Wine prefix."
else
  echo "msgothic.ttc not found; skipping copy."
fi

if [ "$ARG" = "download" ]; then
  download_installer
  INSTALLER="$STABLE_INSTALLER_PATH"
else
  INSTALLER="$ARG"
  [ -f "$INSTALLER" ] || { echo "Installer not found: $INSTALLER" >&2; exit 1; }
fi

echo "Launching FL Studio installer..."
wine "$INSTALLER" || true

echo "When the installer finishes, press Enter here to continue."
read -r

write_config
install_launcher

echo "FL Studio setup complete."
echo "Selected audio mode: $AUDIO_LABEL"
echo "You can try launching it with: fl-studio"