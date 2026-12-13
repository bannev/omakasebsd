#!/bin/sh
#
# Install into a QEMU VM over the serial console and boot the result.
#
# usage: run.sh [install | boot | all]
#
#   install  Boot the install image, run an unattended install with full
#            disk encryption onto a fresh disk.
#   boot     Boot the installed disk, unlock it, log in and check that the
#            root disk is a softraid CRYPTO volume.
#   all      Both (default).
#
# Environment:
#   OMAKASE_IMAGE      install image to test (default: the pinned upstream
#                      installXX.img, downloaded if needed)
#   OMAKASE_HTTP_PORT  host port serving the response file (default: 8807)
#
# Logs go to work/test/. Without hardware virtualization (e.g. on an Apple
# Silicon Mac) the VM is emulated and a run takes a long time.

ROOT=$(cd "$(dirname "$0")/.." && pwd)
. "$ROOT/scripts/lib.sh"

T=$WORK/test
DISK=$T/disk.qcow2
IMAGE=${OMAKASE_IMAGE:-$DL/$OPENBSD_ARCH/install$OSREV.img}
PORT=${OMAKASE_HTTP_PORT:-8807}

# Throwaway credentials of the test VM.
export OMAKASE_TEST_PASSPHRASE='correct horse battery staple'
export OMAKASE_TEST_ROOTPASS='omakase-root'
TEST_USER=chef
TEST_USERPASS='omakase-user'

for _t in qemu-system-x86_64 qemu-img expect python3 curl; do
	command -v $_t >/dev/null 2>&1 || die "$_t not found"
done

# Set QEMU_ARGS to the arguments common to all runs.
# The target disk is the first disk (sd0).
qemu_args() {
	case "$(uname -s)/$(uname -m)" in
	Linux/x86_64)
		if [ -w /dev/kvm ]; then
			_accel='-accel kvm -cpu host'
		else
			_accel='-accel tcg -cpu max'
		fi
		;;
	Darwin/x86_64)	_accel='-accel hvf -cpu host';;
	*)		_accel='-accel tcg -cpu max';;
	esac

	QEMU_ARGS="$_accel -m 2048 -smp 2 -nographic -no-reboot
	    -device virtio-rng-pci
	    -netdev user,id=net0 -device virtio-net-pci,netdev=net0
	    -drive if=none,id=hd0,format=qcow2,file=$DISK
	    -device virtio-blk-pci,drive=hd0,bootindex=1"
}

# Write the autoinstall(8) response file $1.
# Questions that are not listed get the installer's default answer.
# Upstream's install image carries no SHA256.sig for its sets (the image as a
# whole is signed instead, and fetch.sh has checked it), so the installer
# cannot verify them and has to be told to carry on.
write_response_file() {
	cat >"$1" <<EOF
System hostname = omakase
Password for root account = $OMAKASE_TEST_ROOTPASS
Change the default console to com0 = yes
Setup a user = $TEST_USER
Password for user $TEST_USER = $TEST_USERPASS
What timezone are you in = UTC
Which disk is the root disk = sd0
Encrypt the root disk with a (p)assphrase or (k)eydisk = passphrase
New passphrase = $OMAKASE_TEST_PASSPHRASE
Location of sets = disk
Is the disk partition already mounted = no
Which disk contains the install media = sd1
Which sd1 partition has the install sets = a
Continue without verification = yes
EOF
}

install() {
	[ -n "${OMAKASE_IMAGE-}" ] ||
		"$ROOT/scripts/fetch.sh" "$OPENBSD_ARCH/install$OSREV.img"
	[ -f "$IMAGE" ] || die "$IMAGE not found"

	mkdir -p "$T/http"
	rm -f "$DISK"
	qemu-img create -q -f qcow2 "$DISK" 20G

	# The installer fetches the response file from the host, which the VM
	# reaches as 10.0.2.2.
	write_response_file "$T/http/install.conf"
	python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$T/http" \
	    >"$T/http.log" 2>&1 &
	_httpd=$!
	trap 'kill $_httpd 2>/dev/null' EXIT
	_i=0
	until curl -fs -o /dev/null "http://127.0.0.1:$PORT/install.conf"; do
		_i=$((_i + 1))
		[ $_i -lt 50 ] || die "http server did not start, see $T/http.log"
		sleep 0.2
	done

	qemu_args
	# shellcheck disable=SC2086
	expect "$ROOT/test/install.exp" "$T/install.log" \
	    "http://10.0.2.2:$PORT/install.conf" \
	    qemu-system-x86_64 $QEMU_ARGS \
	    -drive "if=none,id=inst,format=raw,readonly=on,file=$IMAGE" \
	    -device virtio-blk-pci,drive=inst,bootindex=0

	kill $_httpd 2>/dev/null
	trap - EXIT
}

boot() {
	[ -f "$DISK" ] || die "$DISK not found; run 'install' first"

	qemu_args
	# shellcheck disable=SC2086
	expect "$ROOT/test/boot.exp" "$T/boot.log" \
	    qemu-system-x86_64 $QEMU_ARGS
}

case ${1-all} in
install)	install;;
boot)		boot;;
all)		install; boot;;
*)		die "usage: run.sh [install | boot | all]";;
esac
