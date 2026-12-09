# Connecting to the Robot

How to connect your PC to the PAL TIAGo Base (PMB-2) and verify that the connection works.

Default robot address: `192.168.10.122`. If your robot uses a different address, replace it in all commands below and set `PMB2_IP=<ip>` when using the scripts.

## 1. Connect to the Wi-Fi

Connect your PC to the Wi-Fi network:

| Setting | Value |
|---|---|
| SSID | `SRA-WIFI` |

Via the system network menu, or from the terminal:

```bash
nmcli device wifi connect "SRA-WIFI" --ask
```

`--ask` prompts for the Wi-Fi password.

Check that you are connected to the right network:

```bash
nmcli -t -f active,ssid dev wifi | grep '^yes'
```

The output should contain `SRA-WIFI`.

### Check the route to the robot

The scripts in this repository require that the robot is **directly reachable**, without a gateway in between. Check it with:

```bash
ping -c 3 192.168.10.122
ip -4 -o route get 192.168.10.122
```

- The ping should get replies.
- The `ip route` output must **not** contain the word `via`. It should show only the interface (`dev ...`) that is connected to the robot network.

## 2. Verify the connection

Work through the three checks in order. Each one tests a bit more than the previous one.

### Check 1: PAL web interface

Open the robot's web interface in a browser:

```
http://192.168.10.122
```

If the page loads, the network connection and the robot's web server are working.

### Check 2: SSH

```bash
ssh pal@192.168.10.122
```

- On the first connection, SSH asks whether to trust the host. Confirm with `yes`.
- A prompt like `pal@pmb2-...:~$` means you are logged in.

Leave the session again with `exit`.

### Check 3: Docker container and RViz

This test checks that ROS 2 communication (DDS) between your PC and the robot works.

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
rviz2 -d /view/Pal-Tiago-PMB2.rviz
```

The folder `rviz-view/` of this repository is mounted into the container as `/view`, so `/view/Pal-Tiago-PMB2.rviz` is the file `rviz-view/Pal-Tiago-PMB2.rviz` on your PC.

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
rviz2 -d /view/Pal-Tiago-PMB2.rviz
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
| `ros2 topic list` shows no robot topics | Check the robot connection, and that the interface shown by `run.sh` (`Robot ... via ...`) is the Wi-Fi interface. Both sides must use the same `ROS_DOMAIN_ID` (the image uses `0`). |
| RViz does not open | Check `DISPLAY`. On the PC, try `xhost +local:docker` once. |
