#!/usr/bin/env bash
# Backs up the important system changes of the PAL robot into robot-backup/ in this repo:
#   robot-backup/pal-config/                              <- ~/.pal/config/ (parameter overrides)
#   robot-backup/maps/                                    <- ~/maps/ (saved maps: .yaml and .pgm)
#   robot-backup/system/mobile_base_controller_reduced.yaml
#                                                         <- speed limits (edited PAL controller file)
# Usage: ./scripts/backup-robot-config.sh   (optional: PMB2_IP=<ip>)
# Needs SSH access as pal@<ip>. Nothing is installed on the robot.
set -euo pipefail

PROJECT="$(cd -- "$(dirname -- "$0")/.." && pwd)"
ROBOT=${PMB2_IP:-192.168.10.122}
DEST="$PROJECT/robot-backup"
SSH="ssh -o ConnectTimeout=6 pal@$ROBOT"

# The controller file edited by hand and the package it belongs to
CTRL_FILE="/opt/pal/alum/share/pmb2_controller_configuration/config/mobile_base_controller.yaml"
CTRL_PKG="pal-alum-pmb2-controller-configuration"

# Download everything into a temp folder first, so a failed run never damages an old backup
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# fetch_dir <dir relative to home on the robot> <name below $TMP>
fetch_dir() {
  mkdir -p "$TMP/$2"
  $SSH "tar -C '$1' -cf - ." | tar -C "$TMP/$2" -xf - \
    || { echo "Could not read ~/$1 on the robot" >&2; exit 1; }
}

echo "Backing up from pal@$ROBOT ..."
fetch_dir ".pal/config" "pal-config"
fetch_dir "maps" "maps"

# Controller file: only back it up if it differs from the PAL package (= the reduced limits are active).
# After a PAL update the file may be the original again. Then the existing backup must not be overwritten.
VERIFY=$($SSH "dpkg -V $CTRL_PKG" 2>/dev/null || true)
SKIPPED_CTRL=0
if [[ "$VERIFY" == *mobile_base_controller.yaml* ]]; then
  mkdir -p "$TMP/system"
  $SSH "cat '$CTRL_FILE'" > "$TMP/system/mobile_base_controller_reduced.yaml" \
    || { echo "Could not read $CTRL_FILE" >&2; exit 1; }
else
  SKIPPED_CTRL=1
fi

# Everything downloaded: replace the old backup
mkdir -p "$DEST"
rm -rf "$DEST/pal-config" "$DEST/maps"
mv "$TMP/pal-config" "$DEST/pal-config"
mv "$TMP/maps" "$DEST/maps"
if [[ $SKIPPED_CTRL -eq 0 ]]; then
  mkdir -p "$DEST/system"
  mv "$TMP/system/mobile_base_controller_reduced.yaml" "$DEST/system/mobile_base_controller_reduced.yaml"
fi

echo
echo "Backup saved to $DEST"
if [[ $SKIPPED_CTRL -eq 1 ]]; then
  echo "WARNING: $CTRL_FILE matches the PAL original." >&2
  echo "         The reduced speed limits are NOT active on the robot (PAL update?)." >&2
  echo "         The existing backup of the controller file was left untouched." >&2
fi
echo "Check 'git status' before committing and make sure no passwords or keys are included."
