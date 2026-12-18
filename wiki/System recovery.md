# PAL robot system recovery (PMB-2 pmb2-26c)

Dec 18, 2026 · Marcel Pater

This page reinstalls the PAL image from the recovery stick and restores your own configuration from the backup partition on the same stick. It works on any PC: every location that depends on your machine or account is held in a variable (section 1).

## 1. Variables

Set these in each new terminal session. Fill in only the empty values.

**On your PC** (stick plugged in and mounted, for example by the file manager):

```bash
PC_STICK=$(findmnt -rno TARGET -S LABEL=BACKUP)
PC_COPY=$HOME/robot-backup
ROBOT_IP=                # fill in, see section 6
echo $PC_STICK
```

If `echo` prints nothing, the partition is not mounted. Find it with `lsblk -o NAME,SIZE,LABEL,MOUNTPOINT` and mount it.

**On the robot** (after logging in over SSH, see section 7):

```bash
BACKUP_MNT=/mnt/usb-BACKUP
BACKUP_DATE=             # fill in: date in the name of the CONFIG folder, e.g. 2026-12-14
BACKUP_DIR=$BACKUP_MNT/CONFIG_$BACKUP_DATE
CFG_SRC=$BACKUP_DIR/opt/pal/alum/share/pmb2_controller_configuration/config
CFG_DST=/opt/pal/alum/share/pmb2_controller_configuration/config
```

| Variable | Where | Meaning |
| --- | --- | --- |
| `PC_STICK` | PC | Mount point of the `BACKUP` partition on your PC |
| `PC_COPY` | PC | Folder on your PC that keeps a copy of the stick contents |
| `ROBOT_IP` | PC | IP address of the robot in your WiFi |
| `BACKUP_MNT` | Robot | Mount point for the `BACKUP` partition |
| `BACKUP_DATE` | Robot | Date in the name of the config folder (visible with `ls $BACKUP_MNT`) |
| `BACKUP_DIR` | Robot | Config folder on the stick |
| `CFG_SRC`, `CFG_DST` | Robot | Controller configuration in the backup and on the robot |

Variables disappear when the terminal closes. To reuse them, save the block in a file (for example `restore-vars.sh` in your home directory) and run `source restore-vars.sh` in each new session.

## 2. Recovery stick layout

The recovery stick is found under the top cover of the robot. It has several partitions:

- `pmb2-26 (alum_25.01 20261116-123921)`: PAL image, ISO is already flashed on the stick and ready to boot
- Partition 2, ESP: EFI System
- Partition 3, Basic Data: part of the system image
- Partition 4, `BACKUP`: your configuration and settings, restored after the image is installed

The `BACKUP` partition contains:

- `PAL-Image.zip`, `PAL-Image/` and `PAL-Image.zip.sha256`: the PAL image and its checksum
- `CONFIG_YYYY-MM-DD/`: your own files, laid out like the robot’s file system

Inside `CONFIG_YYYY-MM-DD/`, a folder named `hidden.<name>` stands for the hidden folder `.<name>` on the robot:

| In the backup | On the robot |
| --- | --- |
| `home/maps` | `~/maps` |
| `home/hidden.pal` | `~/.pal` (default map, robot info, web interface data) |
| `home/hidden.config` | `~/.config` (camera service) |
| `home/hidden.bashrc` | `~/.bashrc` |
| `opt/pal/alum/share/pmb2_controller_configuration/config` | same path (controller configuration) |
| `etc/ros_domain_id` | `/etc/ros_domain_id` |
| `packagelist.txt`, `user-services.txt` | lists for reference, not restored directly |

## 3. Save a copy of the stick contents on your PC

Do this first. It is essential before you flash a new image onto the stick, because flashing erases it. How to flash a new image onto the stick: [How to flash an ISO](https://docs.pal-robotics.com/sdk/25.01/management/flash-iso.html#flash-the-iso-on-an-usb-stick).

```bash
mkdir -p $PC_COPY
rsync -a $PC_STICK/ $PC_COPY/
diff -r $PC_STICK $PC_COPY && echo identical
cd $PC_COPY && sha256sum -c PAL-Image.zip.sha256
```

Both checks must succeed (`identical` and `PAL-Image.zip: OK`).

## 4. Prepare the robot

1. Switch the robot off.
2. Unplug the gamepad USB receiver.
3. Unplug the Intel RealSense camera.
4. Unplug every other USB device.
5. Plug in an HDMI monitor and a keyboard (interface on the left side of the lidar sensor).
6. Plug in an Ethernet cable with network access.
7. Plug the recovery stick into the blue USB 3.0 slot.

## 5. Install the image

The installation wipes the robot’s disk. Make sure the copy from section 3 exists.

1. Start the robot.
2. Press **F2** while it boots to enter the BIOS.
3. In the BIOS, press **F8** to open the boot menu.
4. Select the UEFI entry of the recovery stick, partition 2 (about 118 GB for the stick this guide was written with).
5. Select `Install pmb2-26c (alum_25.01 20261116-123921)`.
6. Choose your keyboard layout.
7. Network connection: make sure an Ethernet connection is active on one of the ports. WiFi can be configured as well. Continue with **Done**.
8. Confirm the destructive-action pop-up with **Continue**.
9. Wait for `Install complete!` in the top left corner and select **Reboot Now**.
10. Unplug the recovery stick and press Enter.
11. The system must boot without errors.

If the BIOS settings were lost, set them as described in [System recovery](https://docs.pal-robotics.com/sdk/25.01/management/system-recovery.html#installation) (section BIOS configuration).

## 6. Set up WiFi

1. Wait until the robot has finished booting.
2. On your PC, connect to the robot’s access point `pmb2-26-Hotspot` (password `PAL-H0tsp0t`).
3. Open `10.42.0.1` in a browser to reach the PAL web interface (user `pal`, password `pal`).
4. Click the **TIAGo Base-26c** icon in the upper right corner.
5. Go to **Networking**, open the three dots at **WiFi profiles** and choose **+ Add new profile**.
6. Give the profile a name (for example the SSID). Switch the slider to **Form** if it shows **Config**. Set the mode to **WiFi Client** and enter the credentials of your WiFi.
7. Collapse **WiFi profiles**, click the settings symbol and choose **Activate**.
8. The connection to the robot’s access point drops. Connect your PC to the same WiFi you configured.
9. On the robot, find its IP address with `ip addr` (the `inet` entry under `wlp2s0`) and store it in `ROBOT_IP` on your PC.
10. Check the connection by opening the robot’s IP address in the browser.

Default passwords are in this page. If other people can reach the robot, change the web interface password and the hotspot password after the setup.

More detail on network profiles: [Basic network management](https://docs.pal-robotics.com/25.01/management/networking/networking-basic.html#basic-management-network-profiles).

## 7. Restore the backed-up configuration

**7.1 Connect.** Plug the recovery stick into the robot and open an SSH session from your PC (password `pal`):

```bash
ssh pal@$ROBOT_IP
```

**7.2 Mount the BACKUP partition.**

```bash
sudo mkdir -p /mnt/usb-BACKUP
sudo mount LABEL=BACKUP /mnt/usb-BACKUP
ls /mnt/usb-BACKUP
```

If the mount by label fails, find the partition with `lsblk -o NAME,SIZE,LABEL`. Look for the partition of about 111 GiB on the stick (usually `sdb4`) and mount it with `sudo mount /dev/<partition> /mnt/usb-BACKUP`.

**7.3 Set the robot variables.** Take the date from the `CONFIG_...` folder name in the `ls` output and run the robot block from section 1. Then check the folder:

```bash
ls $BACKUP_DIR
```

Expected: `etc`, `home`, `opt`, `packagelist.txt`, `user-services.txt`.

**7.4 Copy home folders.**

```bash
rsync -a $BACKUP_DIR/home/maps/ ~/maps/
rsync -a $BACKUP_DIR/home/hidden.pal/ ~/.pal/
rsync -a $BACKUP_DIR/home/hidden.config/ ~/.config/
```

**7.5 Copy the controller configuration.** Without `-a`, so the files stay owned by root.

```bash
sudo cp $CFG_SRC/mobile_base_controller.yaml $CFG_DST/
sudo cp $CFG_SRC/mobile_base_controller_default.yaml $CFG_DST/
ls -l $CFG_DST/mobile_base_controller*.yaml
```

`mobile_base_controller_default.yaml` is the renamed PAL original and serves as a comparison copy.

**7.6 Compare `.bashrc` and adopt differences manually.**

```bash
diff $BACKUP_DIR/home/hidden.bashrc ~/.bashrc
```

**7.7 Check the domain ID.**

```bash
cat /etc/ros_domain_id
```

Expected: `7`. If it differs, restore it (it takes effect after the reboot in 7.11):

```bash
sudo cp $BACKUP_DIR/etc/ros_domain_id /etc/ros_domain_id
```

**7.8 Set the owner of the copied home folders.**

```bash
sudo chown -R $(id -un):$(id -gn) ~/maps ~/.pal ~/.config
```

**7.9 Install packages.** The robot needs internet access for this. Install the packages before you enable the camera service.

```bash
sudo apt update
sudo apt install ros-humble-realsense2-camera ros-humble-compressed-image-transport
```

`packagelist.txt` lists the packages of the old system. Compare it with the new system and install only what you need:

```bash
dpkg --get-selections > ~/packages-new.txt
diff $BACKUP_DIR/packagelist.txt ~/packages-new.txt
```

**7.10 Enable the camera service.** This is a user service: use `systemctl --user` without `sudo`.

```bash
systemctl --user daemon-reload
systemctl --user enable --now realsense.service
sudo loginctl enable-linger $USER
systemctl --user status realsense.service
```

Plug the RealSense camera back in before the service starts, and plug the gamepad receiver back in as well.

**7.11 Unmount and reboot.**

```bash
sync
sudo umount $BACKUP_MNT
sudo reboot
```

## 8. Verify after the reboot

Wait two to three minutes after the reboot, then log in again and run the commands.

| Check | Command | Expected |
| --- | --- | --- |
| Domain ID | `cat /etc/ros_domain_id` | `7` |
| Robot description published | `ros2 topic info /robot_description` | `Publisher count: 1` |
| Controllers loaded | `ros2 control list_controllers` | `mobile_base_controller` is `active` |
| Default map | `ros2 param get /map_server yaml_filename` | path of your map under `~/maps` |
| Camera service | `systemctl --user status realsense.service` | `active (running)` |
| Camera topics | `ros2 topic list` | contains `/camera/camera/color/image_raw` and the `.../compressed` topic |
| Controller change | `ros2 param get /mobile_base_controller linear.x.max_velocity` | value from your modified controller file |

After the map loads, set the start pose again in RViz (2D Pose Estimate).

## 9. Troubleshooting

- **`controller_manager` waits for the robot description, controllers do not load, the web interface shows `Waiting for robot description`.** Check the log of the `robot_state_publisher` in the newest folder under `~/.pal/log`. The error `add_on_module ... is not valid` means the robot info is wrong. The file `~/.pal/robot_info/conf.d/99_robot_info.yaml` must contain `add_on_module: no-add-on` under `robot_info_publisher: ros__parameters:`. It is part of the `hidden.pal` backup. Restart the robot after fixing it.
- **`systemctl --user` says the unit is not found.** The unit file must be at `~/.config/systemd/user/realsense.service`. Do not use `sudo` and run each command separately.
- **The camera service restarts in a loop.** Read the reason with `journalctl --user -u realsense.service -n 30 --no-pager`. Check that the camera package is installed (`ros2 pkg list`, search for `realsense2_camera`), that the Cyclone file named in the unit exists, and that `lsusb` lists the camera.
- **Dashboards in the web interface cannot be edited.** Check that you are logged in to the web interface as the user `pal`.
- **Topics are not visible from your PC or from Docker.** The robot runs on domain 7. Set the same `ROS_DOMAIN_ID` and `RMW_IMPLEMENTATION=rmw_cyclonedds_cpp` on the other device.
- **The gamepad sends no input.** Check which device `/dev/joystick` points to (`ls -l /dev/joystick`). If two receivers are plugged in, leave only the one that is in use.

## 10. References

- [System recovery (PAL OS 25.01)](https://docs.pal-robotics.com/sdk/25.01/management/system-recovery.html#installation): BIOS settings and installation procedure
- [How to flash an ISO](https://docs.pal-robotics.com/sdk/25.01/management/flash-iso.html#flash-the-iso-on-an-usb-stick): create or renew the recovery stick
- [Basic network management](https://docs.pal-robotics.com/25.01/management/networking/networking-basic.html#basic-management-network-profiles): WiFi profiles and troubleshooting
