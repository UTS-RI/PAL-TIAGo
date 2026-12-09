# Connecting to the Robot

How to connect your PC to the PAL TIAGo Base (PMB-2) and verify that the connection works.

Default robot address: `192.168.10.122`. If your robot uses a different address, replace it in all commands below and set `PMB2_IP=<ip>` when using the scripts.

## 1. Connect to the Wi-Fi

Connect your PC to the Wi-Fi network:

| Setting | Value |
|---|---|
| SSID | `SRA-WIFI` |
| PW | `robotics` |


### Check the route to the robot

The scripts in this repository require that the robot is **directly reachable**, with no gateway in between. Check this with:

```bash
ping 192.168.10.122
```

The ping command should receive replies.


## 2. Prepare to work with the PAL TIAGo

### Open the PAL web interface

Open the robot's web interface in a browser:

```
http://192.168.10.122
```

If the page loads, the network connection and the robot's web server are working.

### Establish an SSH connection

```bash
ssh pal@192.168.10.122
```

- On the first connection, SSH asks whether to trust the host. Confirm with `yes`.
- A prompt like `pal@pmb2-...:~$` means you are logged in.
- The PAL TIAGo shell should provide the following information:
    - ROS_DISTRO
    - RMW_IMPLEMENTATION
    - ROS_DOMAIN_ID

Expected answer after the SSH session has been opened successfully:
```bash
ROS_DISTRO         =  humble
RMW_IMPLEMENTATION =  rmw_cyclonedds_cpp
ROS_DOMAIN_ID      =  7
```

You can leave the session by typing `exit`.

### Start Docker container and RViz

This checks that ROS 2 communication (DDS) between the Docker container on your PC and the robot works.

**Prerequisites** (once, see the main README):

- The Docker image is built: `docker build -f docker/Dockerfile -t ros2-pal-image .`
- The robot model is downloaded: `./scripts/fetch-model.sh`

**Start the container** from the project root:

```bash
./scripts/run.sh
```

The script prints the robot address and the network interface it uses, for example `Robot 192.168.10.122 via wlp2s0`.

**Check that the robot's topics are visible** (inside the container):

```bash
ros2 topic list
```

You should see the robot's topics, such as `/tf` or `/scan`-type sensor topics. If only `/parameter_events` and `/rosout` are listed, the DDS connection to the robot is not working.

**Start RViz with the saved configuration:**

```bash
rviz2 -d /view/Pal-Tiago-Base.rviz
```

The `rviz-view/` folder in this repository is mounted into the container as `/view`, so `/view/Pal-Tiago-Base.rviz` corresponds to `rviz-view/Pal-Tiago-Base.rviz` on your PC.

If RViz shows the robot model and live data, everything is working.

## Quick reference

```bash
# Connect
nmcli device wifi connect "SRA-WIFI" --ask

# Check the route (no "via" in the output)
ping -c 3 192.168.10.122
ip -4 -o route get 192.168.10.122

# Check 1: web interface
#   http://192.168.10.122

# Check 2: SSH
ssh pal@192.168.10.122

# Check 3: container, topics and RViz
./scripts/run.sh
ros2 topic list
rviz2 -d /view/Pal-Tiago-Base.rviz
```

## Troubleshooting

| Problem | What to check |
|---|---|
| `SRA-WIFI` is not listed | Are you within range? Is the Wi-Fi adapter on? |
| Ping gets no reply | Wrong Wi-Fi, wrong IP, or the robot is still booting. Wait a minute and retry. |
| Web interface does not load | Try the check with `ping` first. Make sure you use `http://` and the correct IP. |
| SSH times out | Same as ping. Check the IP and the network connection. |
| `Robot is not directly reachable (route goes through a gateway)` | You are not in the robot's network. Connect to `SRA-WIFI`, disconnect other networks (e.g. VPN or Ethernet) that take over the route. |
| `No route to <ip>` | The PC has no connection to the robot's network. Check Wi-Fi. |
| `Robot model missing in .../models` | Run `./scripts/fetch-model.sh` first. |
| `DISPLAY or Xauthority file missing` | Run the script from a graphical session on the PC. |
| `ros2 topic list` shows no robot topics | Check the robot connection and make sure the interface shown by `run.sh` (`Robot ... via ...`) is the Wi-Fi interface. Both sides must use the same `ROS_DOMAIN_ID` (the image uses `7`). |
| RViz does not open | Check `DISPLAY`. On the PC, try `xhost +local:docker` once. |
