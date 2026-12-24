#!/usr/bin/env bash
#
# Install ArduPilot SITL + Gazebo Harmonic + the ardupilot_gazebo plugin
# on Ubuntu 22.04 or 24.04. Safe to run again: finished steps are reused.
#
# Usage: ./install_and_setup.sh [options]     (see --help)

set -Eeuo pipefail

INSTALL_DIR="$HOME/Ardu_dev"
JOBS=""
ASSUME_YES=false
SKIP_PACKAGES=false
SHELL_CONFIG=true

ARDUPILOT_URL="https://github.com/ArduPilot/ardupilot.git"
PLUGIN_URL="https://github.com/ArduPilot/ardupilot_gazebo.git"
GZ_KEYRING="/usr/share/keyrings/pkgs-osrf-archive-keyring.gpg"
GZ_LIST="/etc/apt/sources.list.d/gazebo-stable.list"

usage() {
    cat <<USAGE
Install ArduPilot SITL with Gazebo Harmonic on Ubuntu 22.04 / 24.04.

Usage: $(basename "$0") [options]

  -d, --dir DIR         Where to put the source code (default: ~/Ardu_dev)
  -j, --jobs N          Parallel build jobs (default: based on CPU and memory)
  -y, --yes             Do not ask for confirmation
      --skip-packages   Skip every step that needs sudo (packages already installed)
      --no-shell-config Do not touch ~/.bashrc or ~/.zshrc
  -h, --help            Show this help
USAGE
}

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
info() { printf '    %s\n' "$*"; }
warn() { printf '\033[1;33mWARNING: %s\033[0m\n' "$*" >&2; }
die()  { printf '\033[1;31mERROR: %s\033[0m\n' "$*" >&2; exit 1; }

trap 'printf "\n\033[1;31mERROR: line %s failed: %s\033[0m\nFix the problem and run the script again; finished steps are reused.\nTo continue by hand, see \"If the script fails\" in docs/install.md.\n" "$LINENO" "$BASH_COMMAND" >&2' ERR

while [[ $# -gt 0 ]]; do
    case "$1" in
        -d|--dir)          [[ $# -ge 2 ]] || die "$1 needs a value"; INSTALL_DIR="$2"; shift 2 ;;
        -j|--jobs)         [[ $# -ge 2 ]] || die "$1 needs a value"; JOBS="$2"; shift 2 ;;
        -y|--yes)          ASSUME_YES=true; shift ;;
        --skip-packages)   SKIP_PACKAGES=true; shift ;;
        --no-shell-config) SHELL_CONFIG=false; shift ;;
        -h|--help)         usage; exit 0 ;;
        *)                 usage >&2; die "Unknown option: $1" ;;
    esac
done

# --------------------------------------------------------------- checks

[[ $EUID -ne 0 ]] || die "Do not run this as root or with sudo. It asks for sudo when needed."

# shellcheck disable=SC1091
. /etc/os-release
CODENAME="${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}"
case "$CODENAME" in
    jammy|noble) ;;
    *) die "Gazebo Harmonic packages exist only for Ubuntu 22.04 and 24.04 (found: ${PRETTY_NAME:-unknown})." ;;
esac

INSTALL_DIR="$(realpath -m -- "$INSTALL_DIR")"
[[ "$INSTALL_DIR" =~ ^[A-Za-z0-9_./+-]+$ ]] ||
    die "The install path must not contain spaces or special characters: $INSTALL_DIR"

if [[ -z "$JOBS" ]]; then
    # About 2 GB of memory per compiler process, so small machines do not run out.
    mem_gb=$(awk '/^MemTotal/ {print int($2 / 1024 / 1024)}' /proc/meminfo)
    JOBS=$(( mem_gb / 2 ))
    (( JOBS >= 1 )) || JOBS=1
    (( JOBS <= $(nproc) )) || JOBS=$(nproc)
fi
[[ "$JOBS" =~ ^[1-9][0-9]*$ ]] || die "--jobs must be a positive number"

ARDUPILOT_DIR="$INSTALL_DIR/ardupilot"
PLUGIN_DIR="$INSTALL_DIR/ardupilot_gazebo"
FLIGHTS_DIR="$INSTALL_DIR/flights"
PLANE_DIR="$INSTALL_DIR/flights-plane"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="$INSTALL_DIR/sitl_env.sh"

step "Plan"
info "System:      ${PRETTY_NAME:-$CODENAME}"
info "Install to:  $INSTALL_DIR"
info "Build jobs:  $JOBS"
if $SKIP_PACKAGES; then
    info "Packages:    skipped"
else
    info "Packages:    ArduPilot tools, Gazebo Harmonic, plugin libraries (uses sudo)"
    info "             ArduPilot's own installer also removes modemmanager and brltty"
    info "             (brltty drives braille displays), adds you to the dialout group"
    info "             and adds PATH lines to ~/.profile"
fi
if $SHELL_CONFIG; then
    info "Shell setup: one block in ~/.bashrc and ~/.zshrc (those that exist)"
fi

if [[ -d "$(dirname "$INSTALL_DIR")" ]]; then
    free_gb=$(df -BG --output=avail "$(dirname "$INSTALL_DIR")" | tail -1 | tr -dc '0-9')
    [[ -d "$ARDUPILOT_DIR" ]] || (( free_gb >= 10 )) || warn "Only ${free_gb} GB free; 10 GB is recommended."
fi

if ! $ASSUME_YES; then
    read -r -p "Continue? [y/N] " reply || reply=""
    [[ "$reply" =~ ^[Yy]$ ]] || { echo "Nothing was changed."; exit 0; }
fi

# --------------------------------------------------------------- steps

if ! $SKIP_PACKAGES; then
    step "Installing basic tools"
    sudo apt-get update
    sudo apt-get install -y git curl ca-certificates gnupg lsb-release
fi

command -v git >/dev/null || die "git is not installed (run without --skip-packages)."
mkdir -p "$INSTALL_DIR" "$FLIGHTS_DIR" "$PLANE_DIR"

# clone_repo URL DIR [git clone options]; an existing clone is left as it is
clone_repo() {
    local url="$1" dir="$2"; shift 2
    if [[ -e "$dir/.git" ]]; then
        info "Using the existing copy in $dir (not updated)"
    elif [[ -d "$dir" && -n "$(ls -A "$dir")" ]]; then
        die "$dir exists but is not a git clone. Move it away and run again."
    else
        git clone "$@" "$url" "$dir"
    fi
}

step "Getting ArduPilot"
clone_repo "$ARDUPILOT_URL" "$ARDUPILOT_DIR"
# A leading '-' marks a submodule that was never fetched.
if git -C "$ARDUPILOT_DIR" submodule status --recursive | grep '^-' >/dev/null; then
    git -C "$ARDUPILOT_DIR" submodule update --init --recursive
fi

step "Getting the ArduPilot Gazebo plugin"
clone_repo "$PLUGIN_URL" "$PLUGIN_DIR"

if ! $SKIP_PACKAGES; then
    step "Installing ArduPilot build tools"
    # No STM32 compiler: it is only needed to build firmware for real boards.
    (
        cd "$ARDUPILOT_DIR"
        USER="${USER:-$(id -un)}" DO_AP_STM_ENV=0 DO_PYTHON_VENV_ENV=0 \
            SKIP_AP_COMPLETION_ENV=1 SKIP_AP_GIT_CHECK=1 \
            Tools/environment_install/install-prereqs-ubuntu.sh -y
    )

    step "Installing Gazebo Harmonic"
    if ! dpkg-query -W -f='${Status}' gz-harmonic 2>/dev/null | grep "ok installed" >/dev/null; then
        sudo curl -fsSL https://packages.osrfoundation.org/gazebo.gpg --output "$GZ_KEYRING"
        echo "deb [arch=$(dpkg --print-architecture) signed-by=$GZ_KEYRING] https://packages.osrfoundation.org/gazebo/ubuntu-stable $CODENAME main" |
            sudo tee "$GZ_LIST" >/dev/null
        sudo apt-get update
    fi
    sudo apt-get install -y gz-harmonic

    step "Installing plugin libraries"
    sudo apt-get install -y cmake libgz-sim8-dev rapidjson-dev libopencv-dev \
        libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev \
        gstreamer1.0-plugins-bad gstreamer1.0-plugins-ugly \
        gstreamer1.0-libav gstreamer1.0-gl
fi

step "Writing $ENV_FILE"
# Same search order as ArduPilot's installer. Ubuntu 22.04 has no venv.
VENV_DIR=""
for candidate in "$ARDUPILOT_DIR/venv-ardupilot" "$ARDUPILOT_DIR/venv" \
                 "$ARDUPILOT_DIR/.venv" "$HOME/venv-ardupilot"; do
    if [[ -f "$candidate/bin/activate" ]]; then VENV_DIR="$candidate"; break; fi
done

cat > "$ENV_FILE" <<ENV
# ArduPilot + Gazebo environment for bash and zsh.
# Written by install_and_setup.sh; running it again overwrites this file.
_sitl_venv="$VENV_DIR"
_sitl_ardupilot="$ARDUPILOT_DIR"
_sitl_plugin="$PLUGIN_DIR"
ENV
cat >> "$ENV_FILE" <<'ENV'

# Python tools: MAVProxy, pymavlink, empy
if [ -n "$_sitl_venv" ] && [ -f "$_sitl_venv/bin/activate" ]; then
    case ":$PATH:" in *":$_sitl_venv/bin:"*) ;; *)
        . "$_sitl_venv/bin/activate" ;;
    esac
fi

# Each path is added once, however often this file is loaded.
case ":$PATH:" in *":$_sitl_ardupilot/Tools/autotest:"*) ;; *)
    export PATH="$PATH:$_sitl_ardupilot/Tools/autotest" ;;
esac
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *)
    export PATH="$PATH:$HOME/.local/bin" ;;
esac

export GZ_VERSION=harmonic
case ":${GZ_SIM_SYSTEM_PLUGIN_PATH:-}:" in *":$_sitl_plugin/build:"*) ;; *)
    export GZ_SIM_SYSTEM_PLUGIN_PATH="$_sitl_plugin/build${GZ_SIM_SYSTEM_PLUGIN_PATH:+:$GZ_SIM_SYSTEM_PLUGIN_PATH}" ;;
esac
case ":${GZ_SIM_RESOURCE_PATH:-}:" in *":$_sitl_plugin/models:"*) ;; *)
    export GZ_SIM_RESOURCE_PATH="$_sitl_plugin/models:$_sitl_plugin/worlds${GZ_SIM_RESOURCE_PATH:+:$GZ_SIM_RESOURCE_PATH}" ;;
esac

# Laptops with two graphics chips: run Gazebo on the NVIDIA one
if command -v nvidia-smi >/dev/null 2>&1; then
    alias gz-nvidia='__NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia gz'
fi

unset _sitl_venv _sitl_ardupilot _sitl_plugin
ENV

# The venv's activate script is not written for "set -u".
set +u
# shellcheck disable=SC1090
. "$ENV_FILE"
set -u

step "Building ArduPilot (copter and plane)"
(
    cd "$ARDUPILOT_DIR"
    ./waf configure --board sitl
    ./waf -j "$JOBS" copter
    ./waf -j "$JOBS" plane
)

step "Building the Gazebo plugin"
cmake -S "$PLUGIN_DIR" -B "$PLUGIN_DIR/build" -DCMAKE_BUILD_TYPE=RelWithDebInfo
cmake --build "$PLUGIN_DIR/build" -j "$JOBS"

step "Adding the files used by the guides"
if [[ -e "$FLIGHTS_DIR/square.waypoints" ]]; then
    info "Keeping your $FLIGHTS_DIR/square.waypoints"
elif [[ -f "$REPO_DIR/missions/square.waypoints" ]]; then
    cp "$REPO_DIR/missions/square.waypoints" "$FLIGHTS_DIR/"
    info "Added $FLIGHTS_DIR/square.waypoints"
else
    warn "missions/square.waypoints not found next to this script; skipped"
fi
# The plugin's plane world runs as fast as the computer can. Make a real-time copy.
realtime_world="$PLANE_DIR/zephyr_realtime.sdf"
if [[ -s "$realtime_world" ]]; then
    info "Keeping your $realtime_world"
else
    sed 's|<real_time_factor>[^<]*</real_time_factor>|<real_time_factor>1.0</real_time_factor>|' \
        "$PLUGIN_DIR/worlds/zephyr_runway.sdf" > "$realtime_world.tmp"
    mv "$realtime_world.tmp" "$realtime_world"
    info "Added $realtime_world"
fi

if $SHELL_CONFIG; then
    step "Setting up new terminals"
    begin="# >>> ArduPilot Gazebo SITL >>>"
    end="# <<< ArduPilot Gazebo SITL <<<"
    for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
        [[ -f "$rc" ]] || continue
        if grep -Fx "[ -f \"$ENV_FILE\" ] && . \"$ENV_FILE\"" "$rc" >/dev/null; then
            info "$rc is already set up"
        elif grep -Fx "$begin" "$rc" >/dev/null; then
            warn "$rc has a block for another install folder. Edit it by hand to use $ENV_FILE"
        else
            printf '\n%s\n[ -f "%s" ] && . "%s"\n%s\n' "$begin" "$ENV_FILE" "$ENV_FILE" "$end" >> "$rc"
            info "Added to $rc"
        fi
    done
fi

# --------------------------------------------------------------- verify

step "Checking the result"
failed=0
check() {
    local name="$1"; shift
    if "$@" >/dev/null 2>&1; then info "OK      $name"; else info "FAILED  $name"; failed=1; fi
}
check "Gazebo Sim 8 (Harmonic)"  bash -c 'gz sim --versions | grep "^8\."'
check "ArduCopter SITL"          test -x "$ARDUPILOT_DIR/build/sitl/bin/arducopter"
check "ArduPlane SITL"           test -x "$ARDUPILOT_DIR/build/sitl/bin/arduplane"
check "Gazebo plugin"            test -f "$PLUGIN_DIR/build/libArduPilotPlugin.so"
check "Real-time plane world"    grep "<world " "$realtime_world"
check "sim_vehicle.py"           command -v sim_vehicle.py
check "MAVProxy"                 command -v mavproxy.py
check "Python modules"           python3 -c 'import em, pymavlink, MAVProxy'
(( failed == 0 )) || die "Some checks failed. See Troubleshooting in README.md."

cat <<DONE

Everything is installed. Open a new terminal, or run:   source $ENV_FILE

Terminal 1:
  cd $FLIGHTS_DIR
  gz sim -v4 -r iris_runway.sdf

Terminal 2 (once the drone is visible):
  cd $FLIGHTS_DIR
  sim_vehicle.py -v ArduCopter -f gazebo-iris --model JSON --map --console

Illustrated guides, from first flight to missions:
  $REPO_DIR/scripts/open_guides.sh
DONE
