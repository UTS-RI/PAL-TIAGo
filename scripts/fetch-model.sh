#!/usr/bin/env bash
# Downloads the robot model files (URDF, meshes) from the robot via SSH into models/.
# Needed once, or again after a PAL software update.
# Usage: ./scripts/fetch-model.sh   (optional: PMB2_IP=<ip>)
set -euo pipefail

PROJECT="$(cd -- "$(dirname -- "$0")/.." && pwd)"
ROBOT=${PMB2_IP:-192.168.10.122}
DEST="$PROJECT/models"
mkdir -p "$DEST"

# Stream a tar archive from the robot and unpack it locally
ssh -o ConnectTimeout=6 "pal@$ROBOT" \
  'tar -C /opt/pal/alum -chf - share/pmb2_description share/pal_urdf_utils share/ament_index' \
  | tar -C "$DEST" -xf -

# Verify the key packages are registered
for p in pmb2_description pal_urdf_utils; do
  [[ -e "$DEST/share/ament_index/resource_index/packages/$p" ]] \
    || { echo "Package missing: $p" >&2; exit 1; }
done
echo "Models saved to $DEST"