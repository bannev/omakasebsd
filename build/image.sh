#!/bin/sh
#
# Build the OmakaseBSD install image, work/out/omakasebsd<rev>.img.
#
# usage: image.sh
#
# Has the builder VM make a new image from the pinned OpenBSD install image,
# the patched installer in work/src, the bundled firmware packages and the
# bundled packages. Needs the builder (build/vm.sh create), the patched
# source (scripts/src.sh init) and the packages (build/packages.sh).

ROOT=$(cd "$(dirname "$0")/.." && pwd)
. "$ROOT/scripts/lib.sh"

OUT=$WORK/out/omakasebsd$OSREV.img
UPSTREAM=$OPENBSD_ARCH/install$OSREV.img
VM=$ROOT/build/vm.sh
STAGE=$WORK/out/stage
PKGS=$WORK/packages/$OPENBSD_ARCH

[ -d "$SRC/.git" ] || die "$SRC not found; run scripts/src.sh init"
[ -z "$(git -C "$SRC" status --porcelain)" ] ||
	echo "warning: building with uncommitted changes in $SRC" >&2
ls "$PKGS"/ours/*.tgz "$PKGS"/deps/*.tgz >/dev/null 2>&1 ||
	die "no packages in $PKGS; see build/packages.sh"

# shellcheck disable=SC2046
"$ROOT/scripts/fetch.sh" "$UPSTREAM" $(firmware_files)

# Size the image: the first filesystem holds what the OpenBSD image holds
# plus the firmware packages and the bundled packages, the second the unpacked firmware (about 11M of
# it from the base system). Sizes in megabytes, with room to spare.
size_mb() {
	echo $(( ($(cat "$@" | wc -c) + 1048575) / 1048576 ))
}
_fw=$(firmware_files | sed "s,^,$DL/,")
# shellcheck disable=SC2086
ROOTMB=$(( $(size_mb "$DL/$UPSTREAM") + $(size_mb $_fw) +
    $(size_mb "$PKGS"/ours/*.tgz "$PKGS"/deps/*.tgz) + 16 ))
# shellcheck disable=SC2086
FWMB=$(( ($(for _f in $_fw; do gzip -dc "$_f"; done | wc -c) / 1048576 + 11) * 12 / 10 + 8 ))

rm -rf "$STAGE"
mkdir -p "$STAGE/firmware" "$STAGE/packages"
cp "$PKGS"/ours/*.tgz "$PKGS"/deps/*.tgz "$STAGE/packages"
echo "$BUNDLED_PACKAGES" >"$STAGE/packages/install"
cp "$ROOT/build/pkg-setup.sh" "$STAGE/packages/setup"
cp "$ROOT/signify/omakasebsd-$OSREV-pkg.pub" "$STAGE/packages"
# shellcheck disable=SC2086
cp $_fw "$STAGE/firmware"
cp "$PINNED/$OPENBSD_ARCH/SHA256.sig" "$ROOT/build/mkimage.sh" "$STAGE"
echo "ROOTMB=$ROOTMB" >"$STAGE/sizes"

rm -f "$OUT.tmp"
dd if=/dev/zero of="$OUT.tmp" bs=1048576 count=0 \
    seek=$((ROOTMB + FWMB + 1)) 2>/dev/null

"$VM" start "$OUT.tmp" "ro:$DL/$UPSTREAM"
trap '"$VM" stop' EXIT

# Send the build input and run the build. The new image is the builder's
# second disk, the OpenBSD image its third.
tar -czf - -C "$SRC" distrib -C "$STAGE" . |
	"$VM" ssh 'rm -rf /tmp/omakase && mkdir /tmp/omakase &&
	    tar -xzf - -C /tmp/omakase &&
	    sh /tmp/omakase/mkimage.sh sd1 sd2 /tmp/omakase'

"$VM" stop
trap - EXIT
rm -rf "$STAGE"
mv "$OUT.tmp" "$OUT"
echo "built $OUT ($((ROOTMB + FWMB + 1))M)"
