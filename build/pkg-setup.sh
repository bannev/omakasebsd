#!/bin/sh
#
# Configure a freshly installed system for the bundled packages. The
# installer runs this in the new system at the end of the install; it is
# packages/setup on the install image.
#
# usage: setup [user]
#
# The system boots into the Omarchy desktop of the user: the first console
# runs Omarchy's autologin in place of getty(8), see ttys(5). The desktop
# comes up locked and asks for the user's password. The other consoles
# keep their login prompt (Ctrl-Alt-F2 and up).
#
# Hyprland reaches the graphics and input devices through seatd(8), which
# only serves members of the group _seatd, and wants a private runtime
# directory.

set -u

USER=${1-}
AUTOLOGIN=/usr/local/libexec/omarchy/autologin

rcctl enable seatd

if [ -n "$USER" ] && id "$USER" >/dev/null 2>&1; then
	usermod -G _seatd "$USER"
	cat >>"/home/$USER/.profile" <<'__EOT'

# For Wayland: a private runtime directory. The desktop starts by itself
# on the first console; "start-omarchy" starts it by hand on another.
export XDG_RUNTIME_DIR=/tmp/run-$(id -u)
[ -d "$XDG_RUNTIME_DIR" ] || mkdir -m 700 "$XDG_RUNTIME_DIR"
__EOT
	if [ -x $AUTOLOGIN ]; then
		sed -i "/^ttyC0[[:space:]]/s|\"/usr/libexec/getty std.9600\"|\"$AUTOLOGIN $USER\"|" \
		    /etc/ttys
	fi
fi
