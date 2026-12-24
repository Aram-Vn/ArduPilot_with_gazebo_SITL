# Install details

[Back to the README](../README.md)

- [Requirements](#requirements)
- [Install with the script](#install-with-the-script)
- [If the script fails](#if-the-script-fails)
- [Install by hand](#install-by-hand)
- [Run Gazebo on an NVIDIA card](#run-gazebo-on-an-nvidia-card)
- [Update](#update)
- [Troubleshooting](#troubleshooting)
- [Uninstall](#uninstall)

## Requirements

| | |
|---|---|
| System | Ubuntu 24.04 or 22.04 |
| Disk | About 10 GB free |
| Memory | 8 GB or more recommended |
| Graphics | OpenGL support. A virtual machine needs 3D acceleration turned on |
| Access | `sudo` rights and an internet connection |

Gazebo Harmonic has no packages for other Ubuntu releases. It also cannot be installed next to the old Gazebo Classic (`gazebo11`) without [extra steps](https://gazebosim.org/docs/harmonic/install_gz11_side_by_side).

## Install with the script

Run it as your normal user, not with `sudo`. It asks for your password when it needs it.

```bash
cd ~/Ardu_dev/ArduPilot_with_gazebo_SITL
./scripts/install_and_setup.sh
```

What it does:

1. Downloads ArduPilot and the `ardupilot_gazebo` plugin into `~/Ardu_dev`
2. Installs ArduPilot's build tools, Gazebo Harmonic and the plugin's libraries
3. Builds ArduCopter, ArduPlane and the plugin
4. Adds the sample mission and a real-time plane world for the guides
5. Writes `sitl_env.sh` and loads it from `~/.bashrc` and `~/.zshrc`
6. Checks that every part is in place

If it stops halfway, see [If the script fails](#if-the-script-fails). Existing downloads are reused and never updated or overwritten.

### What changes on your system

ArduPilot's own installer, which the script calls:

- **removes `modemmanager` and `brltty`**, because they interfere with USB flight controllers. Do not use the script as it is if you rely on a mobile modem or a braille display
- adds you to the `dialout` group
- adds lines to `~/.profile`

The script itself adds the Gazebo package source and one marked block to `~/.bashrc` and `~/.zshrc`.

### Options

| Option | Meaning |
|---|---|
| `-d`, `--dir DIR` | Install somewhere other than `~/Ardu_dev`. The path cannot contain spaces |
| `-j`, `--jobs N` | Number of parallel build jobs. Use a low number if the computer runs out of memory |
| `-y`, `--yes` | Do not ask for confirmation |
| `--skip-packages` | Skip everything that needs `sudo`, when the packages are already installed |
| `--no-shell-config` | Leave `~/.bashrc` and `~/.zshrc` alone. Then run `source ~/Ardu_dev/sitl_env.sh` in each new terminal |

### Folders after installing

```text
~/Ardu_dev/
├── ardupilot/                    autopilot source code
├── ardupilot_gazebo/             Gazebo plugin, drone models and worlds
├── flights/                      start the copter here; holds settings and logs
├── flights-plane/                the same for the plane
├── sitl_env.sh                   terminal setup, written by the script
└── ArduPilot_with_gazebo_SITL/   this repository
~/venv-ardupilot/                 Python tools such as MAVProxy (not on Ubuntu 22.04)
```

## If the script fails

**1. Run it again.** Many failures are a lost connection or a busy package manager. Finished downloads and builds are reused.

```bash
cd ~/Ardu_dev/ArduPilot_with_gazebo_SITL
./scripts/install_and_setup.sh
```

**2. If it stops at the same place, continue by hand.** Find the last blue line that starts with `==>`. It names the part that failed. Start at the matching step below and do every step after it.

| The last `==>` line says | Continue from |
|---|---|
| Installing basic tools, Getting ArduPilot, Getting the ArduPilot Gazebo plugin | [Step 1](#step-1-get-the-source-code) |
| Installing ArduPilot build tools | [Step 2](#step-2-install-ardupilots-build-tools) |
| Installing Gazebo Harmonic | [Step 3](#step-3-install-gazebo-harmonic) |
| Installing plugin libraries | [Step 4](#step-4-install-the-plugins-libraries) |
| Writing ... sitl_env.sh, Building ArduPilot, Building the Gazebo plugin | [Step 5](#step-5-set-up-your-terminal), then 6 to 8 |
| Adding the files used by the guides | [Step 7](#step-7-add-the-files-used-by-the-guides), then 5 and 8 |
| Setting up new terminals | [Step 5](#step-5-set-up-your-terminal), then 8 |
| Checking the result | [Step 8](#step-8-check-the-result). It says which step to repeat |

**Common causes**

| The error says | What to do |
|---|---|
| `Could not get lock /var/lib/dpkg/lock` | Ubuntu is installing updates. Wait a few minutes and run the script again |
| `dpkg was interrupted` | Run `sudo dpkg --configure -a`, then the script |
| `Unable to fetch some archives`, `Could not resolve host`, `early EOF` | The connection dropped. Check your internet and run the script again |
| `unmet dependencies` or `held broken packages` | Run `sudo apt --fix-broken install`. Read the list of packages before you agree, then run the script |
| `Killed`, or the computer freezes while building | It ran out of memory. Run the script with `--jobs 2`, or `--jobs 1` |
| `No space left on device` | Free some disk space. About 10 GB is needed |

Still stuck? [Open an issue](https://github.com/Aram-Vn/ArduPilot_with_gazebo_SITL/issues) with your Ubuntu version, the last `==>` line and the error text below it.

## Install by hand

These are the same steps as the script. Use them if the script failed or if you want to see each part. If you used the script and it finished, skip this section.

Run the commands one at a time and stop if one shows an error. The steps use `~/Ardu_dev`.

### Step 1: Get the source code

```bash
sudo apt-get update
sudo apt-get install -y git curl gnupg lsb-release
mkdir -p ~/Ardu_dev/flights ~/Ardu_dev/flights-plane
cd ~/Ardu_dev
[ -e ardupilot/.git ] || git clone https://github.com/ArduPilot/ardupilot.git
git -C ardupilot submodule update --init --recursive
[ -e ardupilot_gazebo/.git ] || git clone https://github.com/ArduPilot/ardupilot_gazebo.git
```

These commands skip what is already downloaded and fetch what is missing, so you can run them again.

If git says that a folder `already exists and is not an empty directory`, the folder was not downloaded with git. Rename it, for example with `mv ardupilot ardupilot-old`, and run the last three commands again.

### Step 2: Install ArduPilot's build tools

Read [what changes on your system](#what-changes-on-your-system) first. `DO_AP_STM_ENV=0` skips the STM32 compiler, which is only needed to build firmware for real flight controllers. `SKIP_AP_COMPLETION_ENV=1` keeps it from adding a line to `~/.bashrc`.

```bash
cd ~/Ardu_dev/ardupilot
DO_AP_STM_ENV=0 SKIP_AP_COMPLETION_ENV=1 Tools/environment_install/install-prereqs-ubuntu.sh -y
```

### Step 3: Install Gazebo Harmonic

```bash
sudo curl -fsSL https://packages.osrfoundation.org/gazebo.gpg --output /usr/share/keyrings/pkgs-osrf-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/pkgs-osrf-archive-keyring.gpg] https://packages.osrfoundation.org/gazebo/ubuntu-stable $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/gazebo-stable.list > /dev/null
sudo apt-get update
sudo apt-get install -y gz-harmonic
```

### Step 4: Install the plugin's libraries

```bash
sudo apt-get install -y cmake libgz-sim8-dev rapidjson-dev libopencv-dev \
  libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev \
  gstreamer1.0-plugins-bad gstreamer1.0-plugins-ugly gstreamer1.0-libav gstreamer1.0-gl
```

### Step 5: Set up your terminal

Add these lines to the end of `~/.bashrc`, or `~/.zshrc` if you use zsh. Then **open a new terminal** and use it for the remaining steps.

```bash
[ -f ~/venv-ardupilot/bin/activate ] && . ~/venv-ardupilot/bin/activate
export PATH=$PATH:$HOME/Ardu_dev/ardupilot/Tools/autotest:$HOME/.local/bin
export GZ_VERSION=harmonic
export GZ_SIM_SYSTEM_PLUGIN_PATH=$HOME/Ardu_dev/ardupilot_gazebo/build:$GZ_SIM_SYSTEM_PLUGIN_PATH
export GZ_SIM_RESOURCE_PATH=$HOME/Ardu_dev/ardupilot_gazebo/models:$HOME/Ardu_dev/ardupilot_gazebo/worlds:$GZ_SIM_RESOURCE_PATH
```

### Step 6: Build

```bash
cd ~/Ardu_dev/ardupilot
./waf configure --board sitl
./waf copter
./waf plane

cd ~/Ardu_dev/ardupilot_gazebo
cmake -S . -B build -DCMAKE_BUILD_TYPE=RelWithDebInfo
cmake --build build -j4
```

If the computer runs out of memory, add `-j2` to both `./waf` build commands, as in `./waf -j2 copter`, and use `-j2` instead of `-j4` in the last line.

### Step 7: Add the files used by the guides

The plugin's plane world has no speed limit and runs several times too fast to fly by hand. The second command makes a copy that runs in real time. Files you already have are kept.

```bash
[ -s ~/Ardu_dev/flights/square.waypoints ] || cp ~/Ardu_dev/ArduPilot_with_gazebo_SITL/missions/square.waypoints ~/Ardu_dev/flights/
[ -s ~/Ardu_dev/flights-plane/zephyr_realtime.sdf ] || sed 's|<real_time_factor>[^<]*<|<real_time_factor>1.0<|' ~/Ardu_dev/ardupilot_gazebo/worlds/zephyr_runway.sdf > ~/Ardu_dev/flights-plane/zephyr_realtime.sdf
```

### Step 8: Check the result

Paste this into a new terminal:

```bash
gz sim --versions
ls ~/Ardu_dev/ardupilot/build/sitl/bin/arducopter ~/Ardu_dev/ardupilot/build/sitl/bin/arduplane
ls ~/Ardu_dev/ardupilot_gazebo/build/libArduPilotPlugin.so
command -v sim_vehicle.py mavproxy.py
python3 -c 'import em, pymavlink, MAVProxy; print("Python tools OK")'
ls ~/Ardu_dev/flights/square.waypoints ~/Ardu_dev/flights-plane/zephyr_realtime.sdf
```

| Command | You should see | If not, repeat |
|---|---|---|
| `gz sim --versions` | A version that starts with `8.` | Step 3 |
| First `ls` | Both paths, no error | Step 6, ArduPilot part |
| Second `ls` | The path, no error | Step 4, then the plugin part of step 6 |
| `command -v` | Two paths | Step 5 if `sim_vehicle.py` is missing, step 2 if `mavproxy.py` is |
| `python3` | `Python tools OK` | Step 2, then step 5 |
| Last `ls` | Both paths, no error | Step 7 |

All good? [Start the simulator](../README.md#quick-start) from step 2 of the quick start.

## Run Gazebo on an NVIDIA card

For laptops with an NVIDIA card next to the built-in graphics. The script sets up `gz-nvidia` if it finds an NVIDIA driver. Use it in place of `gz`:

```bash
gz-nvidia sim -v4 -r iris_runway.sdf
```

`gz-nvidia` is only a shortcut. The long version does the same and works without it:

```bash
__NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia gz sim -v4 -r iris_runway.sdf
```

| Part | Meaning |
|---|---|
| `__NV_PRIME_RENDER_OFFLOAD=1` | Draw this program on the NVIDIA card instead of the built-in graphics |
| `__GLX_VENDOR_LIBRARY_NAME=nvidia` | Use NVIDIA's OpenGL driver for it |
| `gz sim -v4 -r iris_runway.sdf` | The normal Gazebo command |

Both settings apply to this one command only. To check that it worked, run `nvidia-smi` while Gazebo is open: `gz sim` should be in the list of processes.

If you installed by hand, add the shortcut to `~/.bashrc` or `~/.zshrc` yourself, then open a new terminal:

```bash
alias gz-nvidia='__NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia gz'
```

## Update

ArduPilot:

```bash
cd ~/Ardu_dev/ardupilot
git pull
git submodule update --init --recursive
./waf configure --board sitl
./waf copter
./waf plane
```

Plugin:

```bash
cd ~/Ardu_dev/ardupilot_gazebo
git pull
cmake --build build -j4
```

## Troubleshooting

| Problem | What to do |
|---|---|
| `sim_vehicle.py: command not found`, or "you need to install empy" | The terminal is not set up. Open a new one, or run `source ~/Ardu_dev/sitl_env.sh` |
| `gz-nvidia: command not found` | You have no NVIDIA driver, or the terminal is not set up. Use `gz` instead |
| Gazebo cannot find `iris_runway.sdf` | The terminal is not set up. `echo $GZ_SIM_RESOURCE_PATH` should print the `models` and `worlds` folders |
| Gazebo cannot find `zephyr_realtime.sdf` | Run `cd ~/Ardu_dev/flights-plane` first. The file is in that folder |
| Gazebo opens but the drone never reacts | Check that `echo $GZ_SIM_SYSTEM_PLUGIN_PATH` includes `ardupilot_gazebo/build` and that `libArduPilotPlugin.so` is in that folder |
| Terminal 2 is stuck on "Waiting for heartbeat" | Gazebo is not running or is paused. Press play at its bottom left, or restart both with Gazebo first |
| "Address already in use" | An old copy is still running. Find it with `pgrep -af 'gz sim\|arducopter\|arduplane\|mavproxy'` and stop it with `Ctrl+C` in its terminal |
| Arming is refused with messages such as "Accels inconsistent" or "GPS 1: Bad fix" | Normal for the first 20 to 30 seconds. Wait for `pre-arm good` and try again |
| The build is killed or the computer freezes | It ran out of memory. Run the script again with `--jobs 2` |
| Gazebo is slow or the window is black | Update the graphics driver. On a laptop with two graphics chips use `gz-nvidia`. In a virtual machine, turn on 3D acceleration |
| Settings are a mess | Start ArduPilot once with `-w` added to reset them all |

The illustrated guides have more help for problems while flying.

## Uninstall

1. Delete the block between `# >>> ArduPilot Gazebo SITL >>>` and `# <<< ArduPilot Gazebo SITL <<<` in `~/.bashrc` and `~/.zshrc`, and the ArduPilot lines in `~/.profile`. If you installed by hand, also delete the lines you added yourself and any line in `~/.bashrc` that ends in `Tools/completion/completion.bash"`.
2. Delete `ardupilot`, `ardupilot_gazebo` and `sitl_env.sh` in `~/Ardu_dev`, and `~/venv-ardupilot`. Keep `flights` and `flights-plane` if you want your logs.
3. Remove Gazebo with `sudo apt remove gz-harmonic && sudo apt autoremove`. Read the list of packages before you agree.

## Links

- [ArduPilot SITL documentation](https://ardupilot.org/dev/docs/sitl-simulator-software-in-the-loop.html)
- [ardupilot_gazebo plugin](https://github.com/ArduPilot/ardupilot_gazebo)
- [Gazebo Harmonic documentation](https://gazebosim.org/docs/harmonic)
- [MAVProxy documentation](https://ardupilot.org/mavproxy/)
