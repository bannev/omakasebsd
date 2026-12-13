#!/bin/sh
#
# Install into a QEMU VM over the serial console and boot the result.
#
# usage: run.sh [install | boot | all | upstream]
#
#   install   Boot the OmakaseBSD install image, answer the installer's
#             questions and let it install onto a fresh disk.
#   boot      Boot the installed disk, unlock it, log in and check that the
#             root disk is a softraid CRYPTO volume.
#   all       install, then boot (default).
#   upstream  Baseline: unattended, encrypted install of the stock OpenBSD
#             install image from a response file, then boot.
#
# Environment:
#   OMAKASE_IMAGE      image for 'install' (default: the one build/image.sh
#                      makes)
#   OMAKASE_HTTP_PORT  host port serving the response file for 'upstream'
#                      (default: 8807)
#   OMAKASE_NET        'user' (default) for a wired network card with link, or
#                      'none' for a VM without network interfaces
#   OMAKASE_FIRMWARE   'bios' (default) or 'uefi'; use the same value for
#                      'install' and the 'boot' that follows it
#
# Logs go to work/test/; test/watch.sh follows them. Without hardware
# virtualization (e.g. on an Apple Silicon Mac) the VM is emulated and slow.

ROOT=$(cd "$(dirname "$0")/.." && pwd)
. "$ROOT/scripts/lib.sh"
. "$ROOT/scripts/qemu.sh"

T=$WORK/test
DISK=$T/disk.qcow2
IMAGE=${OMAKASE_IMAGE:-$WORK/out/omakasebsd$OSREV.img}
PORT=${OMAKASE_HTTP_PORT:-8807}
FIRMWARE=${OMAKASE_FIRMWARE:-bios}
case ${OMAKASE_NET:-user} in
user)	NET='-netdev user,id=net0 -device virtio-net-pci,netdev=net0';;
none)	NET='-nic none';;
*)	die "OMAKASE_NET must be 'user' or 'none'";;
esac

# Throwaway credentials of the test VM. The one password is the disk
# passphrase and the password of root and of the user.
export OMAKASE_TEST_PASSWORD='correct horse battery staple'
TEST_USER=chef

for _t in $QEMU qemu-img expect python3 curl; do
	command -v $_t >/dev/null 2>&1 || die "$_t not found"
done
case $FIRMWARE in
bios)	;;
uefi)	[ -f "$(qemu_uefi_code)" ] || die "QEMU's UEFI firmware not found";;
*)	die "OMAKASE_FIRMWARE must be 'bios' or 'uefi'";;
esac

# Print the QEMU arguments to boot the target disk, or with an install image
# $1, to boot that with the target disk as first disk (sd0). The BIOS only
# boots the disk with the lowest boot index.
qemu_args() {
	[ $FIRMWARE = bios ] || echo "-drive if=pflash,format=raw,readonly=on,file=$(qemu_uefi_code)
	    -drive if=pflash,format=raw,file=$T/uefi-vars.fd"
	echo "$(qemu_accel) -m 2048 -smp 2 -nographic -no-reboot
	    -device virtio-rng-pci
	    $NET
	    -drive if=none,id=hd0,format=qcow2,file=$DISK
	    -device virtio-blk-pci,drive=hd0,bootindex=1"
	[ $# -eq 0 ] ||
		echo "-drive if=none,id=inst,format=raw,readonly=on,file=$1
		    -device virtio-blk-pci,drive=inst,bootindex=0"
}

# Create an empty target disk and, for UEFI, an empty variable store.
new_disk() {
	mkdir -p "$T"
	rm -f "$DISK" "$T/uefi-vars.fd"
	qemu-img create -q -f qcow2 "$DISK" 20G
	[ $FIRMWARE = bios ] ||
		cp "$(dirname "$(qemu_uefi_code)")/edk2-i386-vars.fd" \
		    "$T/uefi-vars.fd"
}

install() {
	[ -f "$IMAGE" ] || die "$IMAGE not found; run build/image.sh"

	new_disk
	# shellcheck disable=SC2046
	expect "$ROOT/test/install.exp" "$T/install.log" "$TEST_USER" \
	    $QEMU $(qemu_args "$IMAGE")
}

upstream_install() {
	_img=$OPENBSD_ARCH/install$OSREV.img
	"$ROOT/scripts/fetch.sh" "$_img"

	new_disk
	# Questions that are not listed get the installer's default answer.
	# Upstream's install image carries no SHA256.sig for its sets (the
	# image as a whole is signed instead, and fetch.sh has checked it),
	# so the installer cannot verify them and has to be told to carry on.
	mkdir -p "$T/http"
	cat >"$T/http/install.conf" <<EOF
System hostname = omakase
Password for root account = $OMAKASE_TEST_PASSWORD
Change the default console to com0 = yes
Setup a user = $TEST_USER
Password for user $TEST_USER = $OMAKASE_TEST_PASSWORD
What timezone are you in = UTC
Which disk is the root disk = sd0
Encrypt the root disk with a (p)assphrase or (k)eydisk = passphrase
New passphrase = $OMAKASE_TEST_PASSWORD
Location of sets = disk
Is the disk partition already mounted = no
Which disk contains the install media = sd1
Which sd1 partition has the install sets = a
Continue without verification = yes
EOF
	httpd_start "$T/http" "$PORT" install.conf
	trap 'kill $HTTPD_PID 2>/dev/null' EXIT

	# shellcheck disable=SC2046
	expect "$ROOT/test/autoinstall.exp" "$T/install.log" \
	    "http://10.0.2.2:$PORT/install.conf" \
	    $QEMU $(qemu_args "$DL/$_img")

	kill $HTTPD_PID 2>/dev/null
	trap - EXIT
}

boot() {
	[ -f "$DISK" ] || die "$DISK not found; run 'install' first"

	# shellcheck disable=SC2046
	expect "$ROOT/test/boot.exp" "$T/boot.log" $QEMU $(qemu_args)
}

case ${1-all} in
install)	install;;
boot)		boot;;
all)		install; boot;;
upstream)	upstream_install; boot;;
*)		die "usage: run.sh [install | boot | all | upstream]";;
esac
