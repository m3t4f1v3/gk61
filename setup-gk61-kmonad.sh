#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
CONFIG_SRC="$SCRIPT_DIR/gk61.kbd"
CONFIG_DST="/etc/kmonad/gk61.kbd"
UDEV_RULE="/etc/udev/rules.d/99-uinput.rules"
SERVICE_FILE="/etc/systemd/system/kmonad-gk61.service"
PATH_FILE="/etc/systemd/system/kmonad-gk61.path"
DEVICE_PATH="/dev/input/by-id/usb-RY_Micro_Geeky_GK61_Gaming_Keyboard_RYMicro-event-kbd"

if [ "$(id -u)" -ne 0 ]; then
  echo "Run this script with sudo or as root." >&2
  exit 1
fi

if [ ! -f "$CONFIG_SRC" ]; then
  echo "Missing config file: $CONFIG_SRC" >&2
  exit 1
fi

install -d /etc/kmonad
install -m 0644 "$CONFIG_SRC" "$CONFIG_DST"

cat > "$UDEV_RULE" <<'EOF'
KERNEL=="uinput", MODE="0660", GROUP="uinput", OPTIONS+="static_node=uinput"
EOF

cat > "$SERVICE_FILE" <<EOF
[Unit]
Description=KMonad for GK61
After=systemd-udevd.service
ConditionPathExists=$DEVICE_PATH
ConditionPathExists=$CONFIG_DST

[Service]
Type=simple
ExecStart=/usr/bin/kmonad $CONFIG_DST
Restart=on-failure
RestartSec=1

[Install]
WantedBy=multi-user.target
EOF

cat > "$PATH_FILE" <<EOF
[Unit]
Description=Watch for GK61 keyboard
Documentation=man:systemd.path(5)

[Path]
PathExists=$DEVICE_PATH
Unit=kmonad-gk61.service

[Install]
WantedBy=multi-user.target
EOF

udevadm control --reload-rules
udevadm trigger --name-match=uinput
systemctl daemon-reload
systemctl enable --now kmonad-gk61.path

if [ -e "$DEVICE_PATH" ]; then
  systemctl start kmonad-gk61.service
fi

echo "Installed KMonad setup for GK61."
echo "Config: $CONFIG_DST"
echo "Service: $SERVICE_FILE"
echo "Path unit: $PATH_FILE"