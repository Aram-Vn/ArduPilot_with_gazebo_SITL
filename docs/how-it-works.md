# How it works

Ten minutes of background that makes the flying guides easier. [Back to the README](../README.md)

## The parts

```mermaid
flowchart LR
    G["<b>Gazebo</b><br>the world and the physics"]
    A["<b>ArduPilot SITL</b><br>the autopilot"]
    M["<b>MAVProxy</b><br>your prompt, Console and Map"]
    G -- "sensor readings" --> A
    A -- "motor commands" --> G
    A -- "telemetry" --> M
    M -- "your commands" --> A
```

| Part | On a real drone it is | What it does here |
|---|---|---|
| Gazebo | The air, the ground and the drone itself | Works out how the drone moves and what its sensors would measure |
| ArduPilot | The flight controller board | Reads the sensors, decides, and drives the motors |
| MAVProxy | The laptop on the field, called a ground station | Sends your commands and shows what the drone reports |

**SITL** means *Software In The Loop*. The autopilot code is the same as on a real board, but it runs as a normal program and its sensors are simulated. ArduPilot does the flying. Gazebo only answers the question "what happens next?"

That is why you use two terminals: one for the world, one for the autopilot. `sim_vehicle.py` starts ArduPilot and MAVProxy together.

## What happens when you type `takeoff 10`

1. MAVProxy sends the command to ArduPilot as a MAVLink message.
2. ArduPilot checks that it is armed and in a mode that accepts commands.
3. It speeds up the motors and sends the new values to Gazebo.
4. Gazebo works out the lift, moves the drone, and sends back fresh sensor readings.
5. ArduPilot compares its height with 10 metres and corrects the motors.

Steps 3 to 5 repeat hundreds of times a second. This is a **control loop**: measure, compare, correct.

## Words you will meet

| Word | Meaning |
|---|---|
| **Arm / disarm** | Allow or stop the motors. A drone refuses to arm until its checks pass |
| **Pre-arm checks** | Tests of the sensors, GPS and battery. `pre-arm good` means all passed |
| **Flight mode** | Who does the flying: you, the autopilot, or a mix |
| **EKF** | The part that combines all the sensors into one best estimate of position and movement |
| **MAVLink** | The message language between a drone and its ground station |
| **Telemetry** | The live stream of height, speed, battery and more |
| **Parameter** | A stored setting, such as the height for coming home |
| **Waypoint / mission** | A point to fly to, and a list of them flown in order |
| **RTL** | *Return To Launch*: fly back to where it took off |
| **Failsafe** | What the drone does by itself when something breaks |
| **Fence** | An invisible wall it will not cross |

## Modes, from most work to least

| You want to | Copter | Plane |
|---|---|---|
| Fly it yourself | `stabilize` | `manual` |
| Fly it with help | `loiter` | `fbwa` |
| Tell it where to go | `guided` | `guided` |
| Let it fly a plan | `auto` | `auto` |
| Bring it back | `rtl`, which also lands | `rtl`, which only circles. Use `autoland` to land |

## How the programs connect

Useful when something does not connect. These are the defaults for one drone.

| Between | Connection |
|---|---|
| Gazebo and ArduPilot | UDP port 9002 |
| ArduPilot and MAVProxy | TCP port 5760 |
| MAVProxy and another ground station, such as QGroundControl | UDP port 14550 |

## Is it like the real thing?

The autopilot's decisions, modes, commands and settings are the same, so what you learn carries over. Wind, vibration, radio problems and worn parts are missing or simplified. Real flights also need propeller safety, a charged battery and your local drone rules.

## Next

Run `./scripts/open_guides.sh` and start with the copter.
