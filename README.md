# pal-tiago-base

Repository for operating and working with a **PAL Robotics TIAGo Base (PMB-2)** mobile robot from a **ROS 2 Humble** Docker container. The Dockerfile and helper scripts give you a reproducible environment on any Linux machine, including RViz with the robot model and a CycloneDDS setup that talks directly to the robot.

## Repository structure

```
pal-tiago-base/
├── docker/
│   ├── Dockerfile          # ROS 2 Humble image (CycloneDDS, Nav2 RViz plugins)
│   └── cyclonedds.xml      # DDS config, filled in from env vars set by run.sh
├── scripts/
│   ├── run.sh              # Starts the container
│   └── fetch-model.sh      # Downloads URDF and meshes from the robot
├── rviz-view/              # RViz configs (mounted into the container as /view)
│   └── Pal-Tiago-PMB2.rviz
├── models/                 # Robot model files (not committed, see below)
└── README.md
```

## Requirements

- Linux host with an X11 session (the container shows RViz via X11)
- [Docker](https://docs.docker.com/engine/install/) (your user must be allowed to run `docker`)
- Git with SSH access to the UTS GitLab
- A **direct** network connection to the robot (Wi-Fi or Ethernet in the robot's subnet). `run.sh` refuses to start if the route to the robot goes through a gateway.
- SSH access to the robot as user `pal` (only needed for fetching the model)

Default robot address: `192.168.10.122`. Override it with `PMB2_IP=<ip>`.

## Getting started

### 1. Clone

```bash
git clone git@code.research.uts.edu.au:Marcel_Pater/pal-tiago-base.git
cd pal-tiago-base
```

### 2. Build the Docker image

Build from the project root, so that `docker/cyclonedds.xml` is part of the build context:

```bash
docker build -f docker/Dockerfile -t ros2-pal-image .
```

### 3. Fetch the robot model (once)

The URDF and mesh files belong to PAL Robotics and are **not stored in this repository** (license unclear). Download them from the robot with:

```bash
./scripts/fetch-model.sh
```

This streams `pmb2_description`, `pal_urdf_utils` and the matching `ament_index` entries from the robot (`/opt/pal/alum`) into `models/`. Run it once, and again after a PAL software update. With a different robot address:

```bash
PMB2_IP=<ip> ./scripts/fetch-model.sh
```

### 4. Start the container

```bash
./scripts/run.sh                      # interactive shell
./scripts/run.sh -c 'ros2 topic list' # run one command and exit
```

Optional environment variables:

| Variable | Default | Meaning |
|---|---|---|
| `PMB2_IP` | `192.168.10.122` | IP address of the robot |
| `IMAGE` | `ros2-pal-image` | Docker image to start |

## What `run.sh` does

- Checks that the robot is directly reachable and picks the network interface that leads to it (`PMB2_INTERFACE`).
- Checks that the robot model is present in `models/` and that X11 is available.
- Starts the container with host networking and the name `ros2-pal`. Only one container with this name can run at a time.
- Passes `PMB2_IP` and `PMB2_INTERFACE` into the container, where `cyclonedds.xml` uses them.

Mounts inside the container:

| Host | Container | Mode |
|---|---|---|
| `models/` | `/opt/pmb2-model` | read-only |
| `rviz-view/` | `/view` | read-write |
| X11 socket and Xauthority | `/tmp/.X11-unix`, `/tmp/pmb2.xauth` | for RViz |

## Using RViz

Saved RViz configurations live in `rviz-view/`, which is mounted as `/view` in the container. Inside the container:

```bash
rviz2 -d /view/Pal-Tiago-PMB2.rviz
```

Configurations you save to `/view` from inside the container end up in `rviz-view/` on the host.

## Troubleshooting

| Message | Cause and fix |
|---|---|
| `No route to <ip>` | The host has no route to the robot. Check that Wi-Fi or Ethernet is connected to the robot network. |
| `Robot is not directly reachable (route goes through a gateway)` | The robot is not in a directly connected subnet. Connect to the robot's network. |
| `Robot model missing in .../models` | Run `./scripts/fetch-model.sh` first. |
| `DISPLAY or Xauthority file missing` | Start the script from a graphical session, or set `XAUTHORITY`. |
| `fetch-model.sh` times out | Check the robot IP and SSH access as `pal@<ip>`. |
| No topics visible in the container | Check the robot connection and that the interface shown by `run.sh` ("Robot ... via ...") is the right one. |

## Safety

- Keep the emergency stop within reach whenever the robot can move.
- Make sure the area around the robot is clear before sending drive commands.

## Maintainer

Marcel Pater, UTS
