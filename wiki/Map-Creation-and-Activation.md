# Creating and Activating a Map

How to build a new 2D map of an environment with SLAM and make it the active map for localization on the PAL TIAGo Base (PMB-2).

The robot runs two mutually exclusive modes, each managed as a PAL module:

| Module | Purpose |
|---|---|
| `slam` | Builds a new map while the robot drives around |
| `localization` | Localizes the robot in an existing map |

Only one of them should run at a time, so you always stop one before starting the other.

## Prerequisites

- The robot is powered on and reachable (default `192.168.10.122`).
- You have a shell on the robot, for example:
  ```bash
  ssh pal@192.168.10.122
  ```
  The `pal` commands and the `/home/pal/maps` folder are on the robot.
- A way to drive the robot during mapping (joystick, or teleoperation from your laptop).
- The map folder exists:
  ```bash
  mkdir -p /home/pal/maps
  ```

## Part 1: Create a map

### 1. Switch from localization to SLAM

```bash
pal module stop localization
pal module start slam
```

### 2. Drive the robot through the environment

Move the robot slowly through the whole area. Tips for a good map:

- Drive at low speed and avoid fast rotations.
- Cover every area you want the robot to navigate in.
- Close loops by returning to places you have already seen.
- Keep people and moving objects out of the scene where possible.

You can watch the map grow in RViz on your laptop (see the main README).

### 3. Save the map

```bash
ros2 run nav2_map_server map_saver_cli \
  -t /map \
  -f /home/pal/maps/<YYYY-MM-DD>_<location> \
  --free 0.196 --occ 0.65
```

Example used in the lab:

```bash
ros2 run nav2_map_server map_saver_cli -t /map -f /home/pal/maps/2026-12-08_lab --free 0.196 --occ 0.65
```

| Option | Meaning |
|---|---|
| `-t /map` | Topic the map is read from |
| `-f <path>` | Output path **without** file extension |
| `--free 0.196` | Threshold below which a cell is saved as free |
| `--occ 0.65` | Threshold above which a cell is saved as occupied |

This creates two files next to each other:

- `<name>.yaml` (map metadata)
- `<name>.pgm` (map image)

Naming convention: `<YYYY-MM-DD>_<location>`, for example `2026-12-08_lab`.

## Part 2: Activate a map

### 1. Switch from SLAM back to localization

```bash
pal module stop slam
pal module start localization
```

### 2. Load the map

```bash
ros2 service call /map_server/load_map nav2_msgs/srv/LoadMap \
  "map_url: '/home/pal/maps/<YYYY-MM-DD>_<location>.yaml'"
```

Example:

```bash
ros2 service call /map_server/load_map nav2_msgs/srv/LoadMap "map_url: '/home/pal/maps/2026-12-08_lab.yaml'"
```

Note that the path points to the **`.yaml`** file and must be absolute.

### 3. Check the result

The service response contains a `result` field. A value of `0` means the map was loaded successfully. In RViz the loaded map should appear.

If the robot's estimated position does not match its real position, give it an initial pose in RViz with the **2D Pose Estimate** tool.

### 4. Optional: Set the map as the default map

Loading a map with the service (step 2) is not permanent. To make the robot load a map automatically at startup, override the map server parameters in the user config folder on the robot.

PAL's default map is configured here:

```
/opt/pal/alum/share/pal_navigation_cfg/params/nav2_map_server/00_map_server.yaml
```

Do **not** edit this file. It belongs to the PAL installation and may be overwritten by updates. Instead, create your own override in `~/.pal/config/`.

#### Option A: One-liner (recommended)

Creates or overwrites `~/.pal/config/99_default_map.yaml` for the given map:

```bash
printf '/map_server:\n  ros__parameters:\n    use_sim_time: false\n    yaml_filename: "%s"\n  remappings:\n    /tf: tf\n    /tf_static: tf_static\n' "/home/pal/maps/<YYYY-MM-DD>_<location>.yaml" > ~/.pal/config/99_default_map.yaml
```

Example:

```bash
printf '/map_server:\n  ros__parameters:\n    use_sim_time: false\n    yaml_filename: "%s"\n  remappings:\n    /tf: tf\n    /tf_static: tf_static\n' "/home/pal/maps/2026-12-08_lab.yaml" > ~/.pal/config/99_default_map.yaml
```

#### Option B: Change the map in an existing file

If `99_default_map.yaml` already exists, only the `yaml_filename` line needs to change:

```bash
sed -i 's#^\( *yaml_filename:\).*#\1 "/home/pal/maps/<YYYY-MM-DD>_<location>.yaml"#' ~/.pal/config/99_default_map.yaml
```

#### Option C: Edit manually

```bash
nano ~/.pal/config/99_default_map.yaml
```

The file should look like this:

```yaml
/map_server:
  ros__parameters:
    use_sim_time: false
    yaml_filename: "/home/pal/maps/2026-12-08_lab.yaml"
  remappings:
    /tf: tf
    /tf_static: tf_static
```

#### Apply and verify

1. Check that the file is correct and the map exists:
   ```bash
   cat ~/.pal/config/99_default_map.yaml
   ls ~/maps/<YYYY-MM-DD>_<location>.yaml
   ```
2. Restart the robot.
3. After the robot has started, check which map is configured:
   ```bash
   ros2 param get /map_server yaml_filename
   ```
   The output should show the path of your map.

Notes:

- Use an **absolute path** to the `.yaml` file.
- Keep the `.yaml` and `.pgm` file of a map together in the same folder, because the `.yaml` refers to the image file.
- To go back to PAL's default map, delete the override and restart the robot:
  ```bash
  rm ~/.pal/config/99_default_map.yaml
  ```

## Quick reference

```bash
# --- Create a map ---
pal module stop localization
pal module start slam
# ... drive the robot around ...
ros2 run nav2_map_server map_saver_cli -t /map -f /home/pal/maps/<name> --free 0.196 --occ 0.65

# --- Activate a map ---
pal module stop slam
pal module start localization
ros2 service call /map_server/load_map nav2_msgs/srv/LoadMap "map_url: '/home/pal/maps/<name>.yaml'"

# --- Set as default map (loaded at startup) ---
printf '/map_server:\n  ros__parameters:\n    use_sim_time: false\n    yaml_filename: "%s"\n  remappings:\n    /tf: tf\n    /tf_static: tf_static\n' "/home/pal/maps/<name>.yaml" > ~/.pal/config/99_default_map.yaml
# then restart the robot and check: ros2 param get /map_server yaml_filename
```

## Troubleshooting

| Problem | What to check |
|---|---|
| `map_saver_cli` cannot save or times out | Is `slam` running (`pal module info slam`)? Is the `/map` topic published? |
| Save fails with a path error | Does `/home/pal/maps` exist? Create it with `mkdir -p`. |
| `load_map` reports a failure | Is the path absolute and does it point to the `.yaml` file? Do the `.yaml` and `.pgm` both exist? |
| Map loads but the robot is "lost" | Set the initial pose in RViz (2D Pose Estimate). |
| Two modes seem to run at once | Stop the unwanted one first: `pal module stop <name>`. |

## Notes

- Maps are stored on the robot. Copy them to your laptop as a backup, for example:
  ```bash
  scp pal@192.168.10.122:/home/pal/maps/<name>.* ./maps/
  ```
- Loading a map with the service (step 2) is meant for the current session. To load a map automatically at startup, set it as the default map (step 4).
