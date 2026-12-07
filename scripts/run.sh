#!/usr/bin/env bash
# Starts the Docker container for the PAL robot.
# Usage: ./scripts/run.sh               -> interactive shell
#        ./scripts/run.sh -c 'COMMAND'  -> run one command and exit
# Optional: PMB2_IP=<ip> and IMAGE=<name> override the defaults.
set -euo pipefail

# Paths: project folder, robot models, persistent RViz configs
PROJECT="$(cd -- "$(dirname -- "$0")/.." && pwd)"
MODEL="$PROJECT/models"
VIEW="$PROJECT/rviz-view"
IMAGE=${IMAGE:-ros2-pal-image}

# Robot address and the network interface that reaches it directly
ROBOT=${PMB2_IP:-192.168.10.122}
ROUTE=$(ip -4 -o route get "$ROBOT") || { echo "No route to $ROBOT (is Wi-Fi connected?)" >&2; exit 1; }
[[ "$ROUTE" != *" via "* ]] || { echo "Robot is not directly reachable (route goes through a gateway)" >&2; exit 1; }
IFACE=$(sed -n 's/.* dev \([^ ]*\).*/\1/p' <<<"$ROUTE")
XAUTH=${XAUTHORITY:-$HOME/.Xauthority}

# Sanity checks: models present, X11 available
[[ -d "$MODEL/share/ament_index" ]] || { echo "Robot model missing in $MODEL (run ./scripts/fetch-model.sh first)" >&2; exit 1; }
[[ -s "$XAUTH" && -n "${DISPLAY:-}" ]] || { echo "DISPLAY or Xauthority file missing" >&2; exit 1; }
mkdir -p "$VIEW"

echo "Robot $ROBOT via $IFACE"

# Run the container with host networking, X11 for RViz, models (read-only) and /view
exec docker run -it --rm --network host --name ros2-pal \
  --hostname "$(hostname)" \
  -e PMB2_IP="$ROBOT" -e PMB2_INTERFACE="$IFACE" \
  -e DISPLAY -e XAUTHORITY=/tmp/pmb2.xauth \
  -v "$XAUTH:/tmp/pmb2.xauth:ro" \
  -v /tmp/.X11-unix:/tmp/.X11-unix \
  -v "$MODEL:/opt/pmb2-model:ro" \
  -v "$VIEW:/view" \
  "$IMAGE" bash "$@"