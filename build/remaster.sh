#!/bin/sh
#
# Turn a copy of the OpenBSD install image into the OmakaseBSD install image.
# Runs as root on OpenBSD; build/image.sh runs it on the builder.
#
# usage: remaster.sh disk srcdir checksums
#
#   disk       disk holding the image copy, e.g. sd1
#   srcdir     top of the patched OpenBSD source (only distrib/ is needed)
#   checksums  OpenBSD's signed SHA256.sig for the sets
#
# The ramdisk kernel on the image is kept; only the installer scripts in its
# ramdisk are replaced, by the files the ramdisk's list file names with the
# SCRIPT keyword. The result replaces /bsd and /bsd.rd on the image, and the
# image's boot.conf, which points at the bsd.rd in the sets directory, is
# changed to boot it. That bsd.rd, which the installer puts on the installed
# system, stays OpenBSD's, as do all sets, so that the installer can verify
# them against the signed checksums added here.

set -eu

[ $# -eq 3 ] || { echo "usage: remaster.sh disk srcdir checksums" >&2; exit 1; }
DISK=$1
SRCDIR=$2
CHECKSUMS=$3

OSREV=$(sysctl -n kern.osrelease)
ARCH=$(machine)
LISTDIR=$SRCDIR/distrib/$ARCH/ramdisk_cd
IMG=/mnt
RD=/mnt2
TMP=$(mktemp -d /tmp/remaster.XXXXXXXXXX)

cleanup() {
	umount $RD 2>/dev/null || true
	[ -z "${VND-}" ] || vnconfig -u "$VND" 2>/dev/null || true
	umount $IMG 2>/dev/null || true
	rm -rf "$TMP"
}
trap cleanup EXIT

mkdir -p $IMG $RD
mount /dev/${DISK}a $IMG

# Unpack the ramdisk from the ramdisk kernel.
gzip -dc $IMG/bsd >"$TMP/bsd.rd"
rdsetroot -x "$TMP/bsd.rd" "$TMP/mr.fs"
VND=$(vnconfig "$TMP/mr.fs")
mount /dev/${VND}a $RD

# Install the scripts the way distrib/miniroot/list2sh.awk does, and apply
# the list's chmod commands.
sed -n 's/^SCRIPT[[:space:]]*${CURDIR}\/\([^[:space:]]*\)[[:space:]]*\([^[:space:]]*\)$/\1 \2/p' \
    "$LISTDIR/list" |
while read -r _src _dst; do
	echo "ramdisk: $_dst"
	sed -e '/^[ 	]*#[ 	].*$/d' -e '/^[ 	]*#$/d' \
	    <"$LISTDIR/$_src" >"$RD/$_dst"
done
sed -n 's/^SPECIAL[[:space:]]*\(chmod .*\)$/\1/p' "$LISTDIR/list" |
while read -r _cmd; do
	(cd $RD && $_cmd)
done
df -k $RD

umount $RD
vnconfig -u "$VND"
VND=

# Put the ramdisk back and replace the kernels on the image.
rdsetroot "$TMP/bsd.rd" "$TMP/mr.fs"
gzip -9cn "$TMP/bsd.rd" >"$TMP/bsd.gz"
rm -f $IMG/bsd $IMG/bsd.rd
install -c -m 555 -o root -g wheel "$TMP/bsd.gz" $IMG/bsd
ln $IMG/bsd $IMG/bsd.rd
echo 'set image /bsd' >$IMG/etc/boot.conf

install -c -m 644 -o root -g wheel "$CHECKSUMS" \
    "$IMG/$OSREV/$ARCH/SHA256.sig"

df -k $IMG
umount $IMG
echo "remaster: done"
