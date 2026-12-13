#!/bin/sh
#
# An OpenBSD VM for building and testing ports (the Hyprland port lives in
# ports/).
#
# usage: portvm.sh [install | start | stop | ssh [command ...] | push | pull |
#                   build | packages]
#
#   install  Download the install image and do an unattended install.
#   start    Boot the VM in the background. Console log: work/portvm/console.log
#   stop     Shut the VM down.
#   ssh      Log in as root, or run a command.
#   push     Copy ports/ into the VM as /usr/ports/mystuff.
#   pull     Copy /usr/ports/mystuff from the VM back into ports/.
#   build    push, then prepare the VM and build all ports in the background.
#            Progress: portvm.sh ssh tail /home/build.log
#   packages Copy the built packages to work/portvm/<arch>/packages/.
#
# The VM runs the host's architecture where the host can virtualize it
# (arm64 on an Apple Silicon Mac), because an emulated amd64 VM is far too
# slow to compile C++. Ports are the same on both; the amd64 packages are
# built later on amd64.
#
# Environment:
#   PORTVM_ARCH      arm64 or amd64 (default: the host's)
#   PORTVM_SSH_PORT  host port forwarded to the VM's sshd (default: 2280)
#   PORTVM_MEM       memory in MB (default: 12288)
#   PORTVM_CPUS      (default: 8)

set -eu

ROOT=$(cd "$(dirname "$0")/.." && pwd)
# The release key is committed in the main tree; a worktree may not have it.
for _d in "$ROOT" "$(cd "$ROOT" && git rev-parse --path-format=absolute \
    --git-common-dir 2>/dev/null | sed 's,/\.git$,,')"; do
	[ -f "$_d/upstream.conf" ] && CONF=$_d && break
done
[ -n "${CONF-}" ] || { echo "upstream.conf not found" >&2; exit 1; }
. "$CONF/upstream.conf"
OSREV=$(echo "$OPENBSD_VERSION" | tr -d .)
PUBKEY=$CONF/upstream/$OPENBSD_VERSION/openbsd-$OSREV-base.pub

case "$(uname -m)" in
arm64|aarch64)	_host=arm64;;
*)		_host=amd64;;
esac
ARCH=${PORTVM_ARCH:-$_host}
V=$ROOT/work/portvm/$ARCH
DISK=$V/disk.qcow2
IMAGE=$V/install$OSREV.img
KEY=$V/id_ed25519
PIDFILE=$V/qemu.pid
SSH_PORT=${PORTVM_SSH_PORT:-2280}
MEM=${PORTVM_MEM:-12288}
CPUS=${PORTVM_CPUS:-8}
HTTP_PORT=8817

die() {
	echo "${0##*/}: $*" >&2
	exit 1
}

accel() {
	case "$(uname -s)/$_host/$ARCH" in
	Darwin/arm64/arm64|Darwin/amd64/amd64)	echo "-accel hvf -cpu host";;
	Linux/arm64/arm64|Linux/amd64/amd64)
		if [ -w /dev/kvm ]; then
			echo "-accel kvm -cpu host"
		else
			echo "-accel tcg -cpu max"
		fi;;
	*)	echo "-accel tcg -cpu max";;
	esac
}

# Set QEMU to the command line common to all runs.
qemu_cmd() {
	case $ARCH in
	arm64)
		_fw=$(dirname "$(command -v qemu-system-aarch64)")/../share/qemu/edk2-aarch64-code.fd
		[ -f "$_fw" ] || die "UEFI firmware $_fw not found"
		QEMU="qemu-system-aarch64 -M virt $(accel) -bios $_fw";;
	amd64)
		QEMU="qemu-system-x86_64 $(accel)";;
	*)	die "unknown architecture $ARCH";;
	esac
	QEMU="$QEMU -m $MEM -smp $CPUS -display none
	    -device virtio-rng-pci
	    -netdev user,id=net0,hostfwd=tcp:127.0.0.1:$SSH_PORT-:22
	    -device virtio-net-pci,netdev=net0
	    -drive if=none,id=hd0,format=qcow2,file=$DISK
	    -device virtio-blk-pci,drive=hd0,bootindex=1"
}

fetch_image() {
	mkdir -p "$V"
	command -v signify >/dev/null 2>&1 || die "signify not found"
	_url=$OPENBSD_MIRROR/$OPENBSD_VERSION/$ARCH
	[ -f "$V/SHA256.sig" ] || curl -fsSL -o "$V/SHA256.sig" "$_url/SHA256.sig"
	_progress=-sS
	[ -t 2 ] && _progress=--progress-bar
	[ -f "$IMAGE" ] ||
		curl -fL $_progress -o "$IMAGE" "$_url/install$OSREV.img"
	(cd "$V" && signify -C -q -p "$PUBKEY" -x SHA256.sig "install$OSREV.img") ||
		die "bad signature on $IMAGE"
}

install() {
	[ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null &&
		die "VM is running; stop it first"
	fetch_image
	[ -f "$KEY" ] || ssh-keygen -q -t ed25519 -N '' -C portvm -f "$KEY"
	rm -f "$DISK"
	qemu-img create -q -f qcow2 "$DISK" 80G

	mkdir -p "$V/http"
	cat >"$V/http/install.conf" <<EOF
System hostname = portvm
Password for root account = portvm-root
Public ssh key for root account = $(cat "$KEY.pub")
Start sshd(8) by default = yes
Allow root ssh login = prohibit-password
Setup a user = no
What timezone are you in = UTC
Which disk is the root disk = sd0
Location of sets = disk
Is the disk partition already mounted = no
Which disk contains the install media = sd1
Which sd1 partition has the install sets = a
Continue without verification = yes
EOF
	python3 -m http.server "$HTTP_PORT" --bind 127.0.0.1 \
	    --directory "$V/http" >"$V/http.log" 2>&1 &
	_httpd=$!
	trap 'kill $_httpd 2>/dev/null' EXIT
	sleep 1

	qemu_cmd
	# shellcheck disable=SC2086
	expect "$ROOT/scripts/portvm-install.exp" "$V/install.log" \
	    "http://10.0.2.2:$HTTP_PORT/install.conf" "$ARCH" \
	    $QEMU -nographic -no-reboot \
	    -drive "if=none,id=inst,format=raw,readonly=on,file=$IMAGE" \
	    -device virtio-blk-pci,drive=inst,bootindex=0
}

running() {
	[ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null
}

vm_ssh() {
	ssh -q -i "$KEY" -p "$SSH_PORT" -o StrictHostKeyChecking=no \
	    -o UserKnownHostsFile="$V/known_hosts" -o ConnectTimeout=5 \
	    root@127.0.0.1 "$@"
}

start() {
	[ -f "$DISK" ] || die "$DISK not found; run 'install' first"
	running && { echo "already running"; return; }
	qemu_cmd
	# shellcheck disable=SC2086
	$QEMU -serial "file:$V/console.log" -daemonize -pidfile "$PIDFILE"
	_i=0
	until vm_ssh true 2>/dev/null; do
		_i=$((_i + 1))
		[ $_i -lt 60 ] || die "VM did not come up, see $V/console.log"
		sleep 2
	done
	echo "up: $0 ssh"
}

stop() {
	running || { echo "not running"; return; }
	vm_ssh 'shutdown -p now' || true
	_i=0
	while running; do
		_i=$((_i + 1))
		[ $_i -lt 60 ] || { kill "$(cat "$PIDFILE")"; break; }
		sleep 1
	done
	rm -f "$PIDFILE"
}

push() {
	vm_ssh 'mkdir -p /usr/ports/mystuff'
	(cd "$ROOT/ports" && COPYFILE_DISABLE=1 tar cf - --exclude README.md .) |
		vm_ssh 'cd /usr/ports/mystuff && tar xf -'
}

case ${1-} in
install)	install;;
start)		start;;
stop)		stop;;
ssh)		shift; vm_ssh "$@";;
push)		push;;
build)		push
		vm_ssh 'cat >/home/portvm-build.sh' <"$ROOT/scripts/portvm-build.sh"
		vm_ssh 'nohup sh /home/portvm-build.sh >/home/build.log 2>&1 &';;
packages)	# Our packages, into the package repository of this checkout.
		P="$ROOT/packages/$OPENBSD_VERSION/$(vm_ssh machine -a)"
		mkdir -p "$P"
		vm_ssh 'cd /home/packages/$(machine -a)/all && tar chf - \
		    $(ls | grep -E "^(hypr|aquamarine|glaze|crush|quickshell|omarchy-[0-9])")' |
			(cd "$P" && tar xf -)
		(cd "$P" && LC_ALL=C ls -l -- *.tgz |
		    awk '{ $3 = "root"; $4 = "wheel"; print }' >index.txt &&
		    shasum -a 256 -- *.tgz |
		    awk '{ print "SHA256 (" $2 ") = " $1 }' >SHA256)
		cat "$P/index.txt";;
pull)		vm_ssh 'cd /usr/ports/mystuff && tar cf - \
		    $(find . -type f ! -path "*/CVS/*" | grep -v "/pkg/PLIST.orig")' |
			(cd "$ROOT/ports" && tar xf -);;
*)		die "usage: portvm.sh [install | start | stop | ssh [command ...] | push | pull | build | packages]";;
esac
