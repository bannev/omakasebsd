#!/bin/sh
#
# Manage the builder: an OpenBSD VM that does the parts of the build that
# need OpenBSD tools.
#
# usage: vm.sh create | start [disk-image ...] | stop | ssh [command ...]
#
#   create  Install stock OpenBSD from the pinned install image into
#           work/builder/disk.qcow2. Root logs in over SSH with a key made
#           for this builder.
#   start   Boot the builder in the background and wait for SSH. Raw disk
#           images given as arguments are attached as sd1, sd2, ...;
#           read-only if prefixed with "ro:".
#   stop    Shut the builder down.
#   ssh     Run a command on the builder, or open a shell.
#
# Environment:
#   OMAKASE_SSH_PORT   host port forwarded to the builder's sshd
#   OMAKASE_HTTP_PORT  host port serving the response file
#                      (defaults: see scripts/lib.sh)

ROOT=$(cd "$(dirname "$0")/.." && pwd)
. "$ROOT/scripts/lib.sh"
. "$ROOT/scripts/qemu.sh"

B=$WORK/builder
DISK=$B/disk.qcow2
KEY=$B/id_ed25519
PIDFILE=$B/qemu.pid
SSH_PORT=$OMAKASE_SSH_PORT
HTTP_PORT=$OMAKASE_HTTP_PORT

SSH_OPTS="-i $KEY -p $SSH_PORT -o UserKnownHostsFile=$B/known_hosts
    -o StrictHostKeyChecking=accept-new -o IdentitiesOnly=yes
    -o LogLevel=ERROR"

# Arguments common to installing and running the builder. The BIOS only
# boots the disk with the lowest boot index; $1 is the builder disk's.
qemu_args() {
	echo "$(qemu_accel) -m 2048 -smp 2 -no-reboot
	    -device virtio-rng-pci
	    -netdev user,id=net0,hostfwd=tcp:127.0.0.1:$SSH_PORT-:22
	    -device virtio-net-pci,netdev=net0
	    -drive if=none,id=hd0,format=qcow2,file=$DISK
	    -device virtio-blk-pci,drive=hd0,bootindex=$1"
}

running() {
	[ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null
}

builder_ssh() {
	# shellcheck disable=SC2086
	ssh $SSH_OPTS root@127.0.0.1 "$@"
}

create() {
	[ -e "$DISK" ] && die "$DISK exists; remove $B to start over"
	running && die "builder is running"

	_img=$OPENBSD_ARCH/install$OSREV.img
	"$ROOT/scripts/fetch.sh" "$_img"

	mkdir -p "$B/http"
	rm -f "$KEY" "$KEY.pub" "$B/known_hosts"
	ssh-keygen -q -t ed25519 -N '' -C omakasebsd-builder -f "$KEY"
	qemu-img create -q -f qcow2 "$DISK.new" 20G

	# The install image has no SHA256.sig for its sets; fetch.sh has
	# verified the image as a whole.
	cat >"$B/http/install.conf" <<EOF
System hostname = builder
Password for root account = builder
Public ssh key for root account = $(cat "$KEY.pub")
Allow root ssh login = prohibit-password
Change the default console to com0 = yes
What timezone are you in = UTC
Which disk is the root disk = sd0
Location of sets = disk
Is the disk partition already mounted = no
Which disk contains the install media = sd1
Which sd1 partition has the install sets = a
Continue without verification = yes
EOF
	httpd_start "$B/http" "$HTTP_PORT" install.conf
	trap 'kill $HTTPD_PID 2>/dev/null' EXIT

	DISK=$DISK.new
	# shellcheck disable=SC2046
	expect "$ROOT/test/autoinstall.exp" "$B/install.log" \
	    "http://10.0.2.2:$HTTP_PORT/install.conf" \
	    $QEMU $(qemu_args 1) -nographic \
	    -drive "if=none,id=inst,format=raw,readonly=on,file=$DL/$_img" \
	    -device virtio-blk-pci,drive=inst,bootindex=0
	DISK=${DISK%.new}
	mv "$DISK.new" "$DISK"
	echo "builder installed in $DISK"
}

start() {
	[ -f "$DISK" ] || die "$DISK not found; run 'create' first"
	running && die "builder is already running"

	_extra=
	_n=0
	for _img; do
		_n=$((_n + 1))
		_ro=off
		case $_img in
		ro:*)	_ro=on _img=${_img#ro:};;
		esac
		[ -f "$_img" ] || die "$_img not found"
		_extra="$_extra
		    -drive if=none,id=hd$_n,format=raw,readonly=$_ro,file=$_img
		    -device virtio-blk-pci,drive=hd$_n"
	done

	# shellcheck disable=SC2046,SC2086
	$QEMU $(qemu_args 0) $_extra -display none \
	    -serial "file:$B/console.log" -daemonize -pidfile "$PIDFILE"

	echo "waiting for the builder to boot (console: $B/console.log)"
	_i=0
	until builder_ssh -o ConnectTimeout=5 true 2>/dev/null; do
		_i=$((_i + 1))
		running || die "builder exited, see $B/console.log"
		[ $_i -lt 240 ] || die "no SSH after 20 minutes"
		sleep 5
	done
	echo "builder is up"
}

stop() {
	running || { echo "builder is not running"; return; }
	# Every boot relinks the kernel in the background. Let that finish:
	# powering off in the middle of it can leave an unbootable kernel.
	# The pattern is written so that it does not match this command.
	builder_ssh 'while pgrep -qf "[r]eorder_kernel"; do sleep 2; done
	    halt -p' || true
	_i=0
	while running; do
		_i=$((_i + 1))
		if [ $_i -ge 900 ]; then
			kill "$(cat "$PIDFILE")"
			break
		fi
		sleep 1
	done
	rm -f "$PIDFILE"
	echo "builder stopped"
}

case ${1-} in
create)	create;;
start)	shift; start "$@";;
stop)	stop;;
ssh)	shift; builder_ssh "$@";;
*)	die "usage: vm.sh create | start [disk-image ...] | stop | ssh [command ...]";;
esac
