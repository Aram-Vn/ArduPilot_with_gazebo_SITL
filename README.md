<div align="center">

# ArduPilot + Gazebo: learn to fly a simulated drone

Set up a complete drone simulator on Ubuntu with one script, then learn to fly it with illustrated guides.<br>
No drone or flying experience needed.

![Ubuntu 22.04 | 24.04](https://img.shields.io/badge/Ubuntu-22.04%20%7C%2024.04-E95420?logo=ubuntu&logoColor=white)
![Gazebo Harmonic](https://img.shields.io/badge/Gazebo-Harmonic-F58113)
![ArduPilot Copter and Plane](https://img.shields.io/badge/ArduPilot-Copter%20%26%20Plane-0F4461)

<table>
<tr>
<td width="50%"><img src="docs/copter/shot-hover.jpg" alt="The Iris quadcopter hovering above the runway in Gazebo"></td>
<td width="50%"><img src="docs/plane/shot-air.jpg" alt="The Zephyr flying wing above the runway in Gazebo"></td>
</tr>
<tr>
<td align="center"><b>Copter:</b> hover, move, fly missions</td>
<td align="center"><b>Plane:</b> take off, circle, land by itself</td>
</tr>
</table>

**[Read the guides online](https://aram-vn.github.io/ArduPilot_with_gazebo_SITL/)**

[Quick start](#quick-start) · [Guides](#guides) · [How it works](docs/how-it-works.md) · [Install details](docs/install.md) · [Troubleshooting](docs/install.md#troubleshooting)

</div>

## What you get

- **The real autopilot.** ArduPilot is the software that flies real drones. Here it runs on your computer instead of a flight controller.
- **A 3D world.** Gazebo simulates the physics and the sensors, and shows you the flight.
- **Safe mistakes.** Crash it, fly into a fence or switch off the GPS. A restart puts the drone back on the runway, and adding `-w` to `sim_vehicle.py` once resets every setting.

## Quick start

You need Ubuntu 24.04 or 22.04, about 10 GB of free disk space and `sudo` rights.

**1. Install**

```bash
mkdir -p ~/Ardu_dev && cd ~/Ardu_dev
git clone https://github.com/Aram-Vn/ArduPilot_with_gazebo_SITL.git
cd ArduPilot_with_gazebo_SITL
./scripts/install_and_setup.sh
```

The script shows its plan and asks before it starts. If it fails, [this page](docs/install.md#if-the-script-fails) shows how to continue by hand.

> [!IMPORTANT]
> ArduPilot's own installer, which the script runs, removes the `modemmanager` (mobile modems) and `brltty` (braille displays) packages. See [what changes on your system](docs/install.md#what-changes-on-your-system).

**2. Start the simulator**

Open two new terminals. Start Gazebo in the first:

```bash
cd ~/Ardu_dev/flights
gz sim -v4 -r iris_runway.sdf
```

When you can see the drone on the runway, start ArduPilot in the second:

```bash
cd ~/Ardu_dev/flights
sim_vehicle.py -v ArduCopter -f gazebo-iris --model JSON --map --console
```

**3. Fly**

Wait 20 to 30 seconds until the Console window says `pre-arm good`. Then type these in the second terminal, one at a time:

```text
mode guided
arm throttle
takeoff 10
```

The drone climbs to 10 metres and hovers. Bring it home with:

```text
mode rtl
```

That was your first flight. The guides take it from here.

## Guides

**[Read them online](https://aram-vn.github.io/ArduPilot_with_gazebo_SITL/)**, or open your own copy, which is served from your computer:

```bash
./scripts/open_guides.sh
```

| | Guide | What you learn |
|---|---|---|
| 1 | [How it works](docs/how-it-works.md) | The parts of a drone system and the words you will meet |
| 2 | [Run the copter](https://aram-vn.github.io/ArduPilot_with_gazebo_SITL/copter/index.html) | Start, stop, reset, and what each part of the commands means |
| 3 | [Fly the copter](https://aram-vn.github.io/ArduPilot_with_gazebo_SITL/copter/flying.html) | First flight, moving by command and by stick, flight modes, missions, a safety fence, and what happens when GPS fails |
| 4 | [Run the plane](https://aram-vn.github.io/ArduPilot_with_gazebo_SITL/plane/index.html) | Start, stop and reset the plane |
| 5 | [Fly the plane](https://aram-vn.github.io/ArduPilot_with_gazebo_SITL/plane/flying.html) | Takeoff, steering, automatic landing, and why a plane is not a copter |
| Any time | [Gazebo camera](https://aram-vn.github.io/ArduPilot_with_gazebo_SITL/gazebo/camera.html) | Following the drone, other ways to watch, mouse controls |

Guides 2 to 5 are web pages with screenshots from real simulator flights, diagrams, copy buttons and steps to tick off.

## What is in this repository

```text
├── scripts/
│   ├── install_and_setup.sh   installs and builds everything
│   ├── open_guides.sh         opens the guides in your browser
│   └── check_links.py         finds broken links in the guides
├── docs/
│   ├── index.html             start page of the illustrated guides
│   ├── copter/ plane/ gazebo/ the guides and their screenshots
│   ├── how-it-works.md        the ideas behind it
│   └── install.md             options, manual install, updating, troubleshooting
└── missions/
    └── square.waypoints       a ready-made mission to fly
```

## What was tested

Everything was built and flown on Ubuntu 24.04 with Gazebo Sim 8.16, ArduPilot 4.8.0-dev (`63841147ce`) and ardupilot_gazebo `08b6199`. The script installs the newest ArduPilot and plugin code, so yours may differ. Ubuntu 22.04 is supported by all three projects but has not been tried here. Each guide says at the bottom what was flown and what was not.

## Credits

This repository is a guide to other people's excellent work: [ArduPilot](https://ardupilot.org), [ardupilot_gazebo](https://github.com/ArduPilot/ardupilot_gazebo), [Gazebo](https://gazebosim.org) and [MAVProxy](https://ardupilot.org/mavproxy/). It is not an official project of any of them. The map pictures in the guides are MAVProxy screenshots showing Microsoft satellite imagery.
# ArduPilot_with_gazebo_SITL

## License

The scripts, guides and sample mission are under the [MIT License](LICENSE). It does not cover the satellite imagery in the map screenshots, or ArduPilot, Gazebo and the other software the script downloads. Those keep their own terms.
