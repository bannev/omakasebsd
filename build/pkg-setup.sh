#!/bin/sh
#
# Configure a freshly installed system for the bundled packages. The
# installer runs this in the new system at the end of the install; it is
# packages/setup on the install image.
#
# usage: setup [user]
#
# Hyprland reaches the graphics and input devices through seatd(8), which
# only serves members of the group _seatd, and wants a private runtime
# directory.

set -u

USER=${1-}

rcctl enable seatd

if [ -n "$USER" ] && id "$USER" >/dev/null 2>&1; then
	usermod -G _seatd "$USER"
	cat >>"/home/$USER/.profile" <<'__EOT'

# For Wayland: a private runtime directory. Start the desktop with
# "start-hyprland" after logging in on the console.
export XDG_RUNTIME_DIR=/tmp/run-$(id -u)
[ -d "$XDG_RUNTIME_DIR" ] || mkdir -m 700 "$XDG_RUNTIME_DIR"
__EOT
fi
