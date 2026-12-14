# Restoring the PMB-2 (pmb2-26c) from backup

*Updated: 2026-12-14 · Robot pmb2-26c · Backup folder `pmb2-26c-2026-12-14` · PAL OS 25.01 (ROS 2 Humble)*

## 1. Purpose and overview

This guide describes how to bring the robot back to its state of 14 December 2026 after a system failure or a reinstall. The procedure has three parts:

1. **Reinstall the PAL system** (recovery stick built from `PAL-Image.zip`).
2. **Restore your own data and settings from the backup** (home directory, system files, services).
3. **Verify operation** (checklist at the end).

> **Important:** The PAL recovery guide describes a reinstall with the default storage layout. That this wipes the disk and removes your own data is an assumption; the PAL documentation does not say so explicitly. Plan as if everything of your own is gone after the installation. That is what the backup is for.

## 2. Backup stick contents (label `ROBOBACKUP`, ext4)

| File / folder | Contents |
| --- | --- |
| `PAL-Image.zip` | PAL system image (4.2 GB), basis for the recovery stick |
| `PAL-Image.zip.sha256` | Checksum for the image |
| `pmb2-26c-2026-12-14/home-pal.tar.gz` | Home directory of `pal` (about 218 MB) |
| `pmb2-26c-2026-12-14/system-config.tar.gz` | `/etc/ros_domain_id`, `/etc/udev/rules.d`, `/etc/hosts`, `/etc/fstab`, `/etc/netplan` |
| `pmb2-26c-2026-12-14/paketliste.txt` | List of all installed packages (`dpkg --get-selections`) |
| `pmb2-26c-2026-12-14/user-dienste.txt` | List of user services (`systemctl --user list-unit-files`) |

**What matters in the home backup:**

- `~/maps/2026-12-08_lab.yaml` and `.pgm`: the custom map
- `~/.pal/config/99_default_map.yaml`: makes the custom map the default map
- `~/.pal/config/99_speed_limit.yaml`: speed limit
- `~/.config/systemd/user/realsense.service`: autostart of the RealSense camera
- `~/.bashrc`: shell settings

**Security note:** `system-config.tar.gz` contains `/etc/netplan/50-wifi.yaml`, probably with the Wi-Fi password in plain text. Store the stick safely.

**Not in the backup:** The system itself (it comes from the PAL image), PAL calibration data outside `/home/pal` (if any exist, ask PAL beforehand), and data on the laptop (Docker project `~/UTS`).

## 3. Preparation

- Have a second USB stick ready (at least 8 GB) for the recovery stick. **Do not flash the backup stick**, flashing overwrites it.
- Have a USB keyboard ready and, if the robot has no screen, an HDMI monitor (HDMI connector at the base of the robot according to the PAL documentation).
- Before the reinstall, **photograph the current BIOS settings** if the robot still boots.
- If still possible, **make an extra backup** (see section 9) before the system is overwritten.
- Ask PAL support whether robot-specific data (calibration, serial numbers) must be saved separately before a reinstall.

## 4. Create the recovery stick (on the laptop)

1. Copy `PAL-Image.zip` from the backup stick to the laptop and verify the checksum:

   ```bash
   cd /media/marci/ROBOBACKUP
   sha256sum -c PAL-Image.zip.sha256
   ```

   Expected: `PAL-Image.zip: OK`.
2. Unzip it. The `.iso` file is inside:

   ```bash
   unzip PAL-Image.zip -d ~/pal-image
   ```
3. Flash the second stick with **Gnome Disks** (“Restore Disk Image”). The exact procedure is in the PAL guide: [How to flash an ISO](https://docs.pal-robotics.com/sdk/25.01/management/flash-iso.html#flash-the-iso-on-an-usb-stick).

   Make sure you select the right target device. Flashing overwrites the stick completely.

## 5. Configure the BIOS

According to the PAL guide ([System recovery](https://docs.pal-robotics.com/sdk/25.01/management/system-recovery.html#installation), section BIOS configuration), the BIOS of the control computer must have these settings. This applies to the PAL OS 25.01 documentation; check whether other values apply to your OS version.

1. Switch the robot on and press **F2** (or **F11**, depending on the model) repeatedly until the BIOS appears.
2. Under `System Performance`, select `ASUS Optimal`.
3. Press **F7** to enter `Advanced Mode`.
4. `Advanced > CPU Configuration`: set `Intel Adaptive Thermal Monitor` to **Disabled** and `Intel Virtualization Technology` to **Disabled**.
5. `Advanced > CPU Configuration > CPU Power Management Configuration`: if present, set `EIST` to **Disabled**; set `CPU C states` to **Disabled**.
6. `Boot > Boot Configuration`: set `Wait for F1 if error` to **Disabled**.
7. Choose `Exit` and `Save Changes & Reset`, then shut the robot down.

## 6. Reinstall the system

The following steps follow the PAL guide ([System recovery](https://docs.pal-robotics.com/sdk/25.01/management/system-recovery.html#installation)):

1. Plug the recovery stick into a free USB port of the robot and connect keyboard (and monitor).
2. Switch the robot on, press **F2** or **F11**, open the boot menu in the BIOS with **F8** and select the software USB stick.
3. Select `Install <name of your robot>` and follow the instructions.
4. Choose language and keyboard. For the storage layout (Guided storage), accept the **default settings** unless you need something else.
5. Confirm with `Done` and `Continue` and wait for the installation to finish.
6. When it is done, remove the stick and restart the robot.

The installation probably erases the previous contents of the disk. Check the backup first (section 3).

## 7. Restore the backup

The robot must be reachable on the network for this (see 7.1). All commands below run on the robot, over SSH or with a keyboard attached.

### 7.1 Network

After a reinstall the Wi-Fi connection may be missing. A copy of the old configuration is in the system backup (`etc/netplan/50-wifi.yaml`); restoring it is described in 7.5. If the robot gets a new IP address, enter it in the laptop project later (section 8).

### 7.2 Mount the backup stick

```bash
lsblk -o NAME,SIZE,FSTYPE,LABEL
sudo mkdir -p /mnt/stick
sudo mount /dev/sdb1 /mnt/stick
ls /mnt/stick
```

The device (`sdb1`) may differ. It has the label `ROBOBACKUP` and about 114 GB. **Never use `sda`**, that is the internal disk.

### 7.3 Unpack the home backup (into a temporary folder)

The archive is deliberately not extracted over the new home directory. The fresh system has its own files in `~/.pal`, which an overwrite could change (I do not know which ones).

```bash
mkdir -p ~/restore
tar xzf /mnt/stick/pmb2-26c-2026-12-14/home-pal.tar.gz -C ~/restore
ls ~/restore/home/pal
```

### 7.4 Copy back selectively

```bash
# Map
cp -a ~/restore/home/pal/maps ~/

# PAL overrides (default map, speed limit)
mkdir -p ~/.pal/config
cp -a ~/restore/home/pal/.pal/config/. ~/.pal/config/

# Camera service
mkdir -p ~/.config/systemd/user
cp -a ~/restore/home/pal/.config/systemd/user/realsense.service ~/.config/systemd/user/
```

Do **not blindly overwrite** `.bashrc`, because a new PAL OS version may preconfigure it differently. Compare it and adopt changes selectively:

```bash
diff ~/restore/home/pal/.bashrc ~/.bashrc
```

Also check that the path in `99_default_map.yaml` (`/home/pal/maps/2026-12-08_lab.yaml`) exists:

```bash
cat ~/.pal/config/99_default_map.yaml
ls /home/pal/maps
```

### 7.5 Restore system files (selectively)

```bash
mkdir -p ~/restore-sys
sudo tar xzf /mnt/stick/pmb2-26c-2026-12-14/system-config.tar.gz -C ~/restore-sys
cat ~/restore-sys/etc/ros_domain_id
```

**Domain ID** (it was 7 in the backup):

```bash
echo 7 | sudo tee /etc/ros_domain_id
```

**Wi-Fi** (only if it does not connect; look at the network files first):

```bash
ls ~/restore-sys/etc/netplan
sudo cp ~/restore-sys/etc/netplan/50-wifi.yaml /etc/netplan/
sudo netplan try
```

`netplan try` applies the change temporarily and rolls it back if you do not confirm. That protects you from losing the connection.

**Do not restore:**

- `/etc/udev/rules.d/40-pal-*.rules`: these belong to the PAL system and come with the reinstall. The backup contains no rules of your own.
- `/etc/fstab` and `/etc/hosts`: only compare them (`diff`), do not overwrite, because a reinstall creates new partition IDs.

### 7.6 Compare and reinstall packages

```bash
dpkg --get-selections > ~/paketliste-neu.txt
diff /mnt/stick/pmb2-26c-2026-12-14/paketliste.txt ~/paketliste-neu.txt | less
```

Lines with `<` exist only on the old system. From our work, this package is relevant:

```bash
sudo apt update
sudo apt install ros-humble-compressed-image-transport
```

The package creates the compressed camera image (`/camera/camera/color/image_raw/compressed`) for the PAL web interface. Other wanted packages (for example the editor `micro`) can be derived from the difference. The RealSense packages (`ros-humble-realsense2-camera` and others) were already present; check with `ros2 pkg list | grep realsense`.

### 7.7 Enable the camera service

```bash
systemctl --user daemon-reload
systemctl --user enable --now realsense.service
sudo loginctl enable-linger pal
systemctl --user status realsense.service
```

The service starts the driver with an empty environment (`env -i`), because the PAL package `pal-alum-realsense2-camera-msgs` shadows the matching package from `/opt/ros/humble` (error `undefined symbol ... RGBD`). It passes `ROS_DOMAIN_ID=7`, `RMW_IMPLEMENTATION` and `CYCLONEDDS_URI` explicitly. After a reinstall, check:

- whether the Cyclone configuration is still at `/opt/pal/alum/share/cyclone_robot_cfg/config/cyclone_config_control.xml`,
- whether the domain ID is still 7 (`cat /etc/ros_domain_id`); otherwise adjust the unit.

### 7.8 Clean up and restart

```bash
sync
sudo umount /mnt/stick
rm -r ~/restore ~/restore-sys
sudo reboot
```

## 8. Functional check after the restart

| Check | Command | Expected |
| --- | --- | --- |
| Domain ID | `cat /etc/ros_domain_id` and `echo $ROS_DOMAIN_ID` | `7` |
| Robot stack visible | `ros2 topic list` | full list (navigation, `/scan`, `/tf`, `/joy`) |
| Map active | `ros2 param get /map_server yaml_filename` | `/home/pal/maps/2026-12-08_lab.yaml` |
| Camera service | `systemctl --user status realsense.service` | `active (running)` |
| Camera topics | `ros2 topic list \| grep camera` | `/camera/camera/color/image_raw` and `.../compressed` |
| Gamepad | `ls -l /dev/joystick`, `ros2 topic echo /joy` | link points to the device in use, input arrives |
| Web interface | browser, `http://<robot IP>` | dashboard camera widget works with the compressed topic |

After loading the map, set the start pose in RViz again (`2D Pose Estimate`).

**Gamepad:** Both rules in `/etc/udev/rules.d/40-pal-joystick.rules` assign the link `/dev/joystick`. If two receivers are plugged in, the unused one (F710, XInput, `046d:c21f`) can get the link and the gamepad stays silent. The simplest fix is to leave the unused receiver unplugged.

**Laptop / Docker:** The project `~/UTS/pal-tiago-humble` lives on the laptop and is not affected. If the robot has a new IP after the reinstall, set it at start (`PMB2_IP=<ip> tiago`) or in `scripts/run.sh`. Domain 7 and `rmw_cyclonedds_cpp` are set in the Dockerfile and must match the robot's domain.

## 9. Extra backup before an intervention

If the robot still runs, create a current backup before the reinstall (stick mounted at `/mnt/stick`):

```bash
BACKUP=/mnt/stick/pmb2-26c-$(date +%F)
mkdir -p $BACKUP
tar czf $BACKUP/home-pal.tar.gz --numeric-owner --exclude=home/pal/.ros/log -C / home/pal
sudo tar czf $BACKUP/system-config.tar.gz --numeric-owner -C / etc/ros_domain_id etc/udev/rules.d etc/hosts etc/fstab etc/netplan
dpkg --get-selections > $BACKUP/paketliste.txt
systemctl --user list-unit-files > $BACKUP/user-dienste.txt
gzip -t $BACKUP/home-pal.tar.gz && gzip -t $BACKUP/system-config.tar.gz && echo OK
```

## 10. Known uncertainties

- Whether the PAL reinstall deletes the home directory is not documented (assumption: yes).
- It is open whether calibration data lives outside `/home/pal` and whether the PAL image contains it. Ask PAL beforehand.
- The restore has not been tested on a real robot. A trial extraction of the archives on the laptop is recommended.
- The steps for restoring an override under `~/.pal/config` (default map) assume that the new PAL OS version loads these files as before. After the restart, check with `ros2 param get /map_server yaml_filename`.

## 11. References (PAL Robotics)

- [System recovery (PAL OS 25.01)](https://docs.pal-robotics.com/sdk/25.01/management/system-recovery.html#installation): BIOS settings and installation procedure
- [How to flash an ISO on a USB stick](https://docs.pal-robotics.com/sdk/25.01/management/flash-iso.html#flash-the-iso-on-an-usb-stick): create the recovery stick
- [PAL OS 25.01 documentation, Robot management](https://docs.pal-robotics.com/sdk/25.01/management.html): further management topics
- [PAL support](https://docs.pal-robotics.com/sdk/25.01/general/getting-support.html): for questions about calibration data and recovery
