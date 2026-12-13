#!/bin/sh
#
# Build the OmakaseBSD install image, work/out/omakasebsd<rev>.img.
#
# usage: image.sh
#
# Copies the pinned OpenBSD install image and has the builder VM replace the
# installer in it with the patched one from work/src. Needs the builder
# (build/vm.sh create) and the patched source (scripts/src.sh init).

ROOT=$(cd "$(dirname "$0")/.." && pwd)
. "$ROOT/scripts/lib.sh"

OUT=$WORK/out/omakasebsd$OSREV.img
UPSTREAM=$OPENBSD_ARCH/install$OSREV.img
VM=$ROOT/build/vm.sh

[ -d "$SRC/.git" ] || die "$SRC not found; run scripts/src.sh init"
[ -z "$(git -C "$SRC" status --porcelain)" ] ||
	echo "warning: building with uncommitted changes in $SRC" >&2

"$ROOT/scripts/fetch.sh" "$UPSTREAM"
mkdir -p "$WORK/out"
cp "$DL/$UPSTREAM" "$OUT.tmp"

"$VM" start "$OUT.tmp"
trap '"$VM" stop' EXIT

# Send the patched source, the build script and the signed checksums, then
# run the build. The image copy is the builder's second disk.
tar -czf - -C "$SRC" distrib -C "$ROOT/build" remaster.sh \
    -C "$PINNED/$OPENBSD_ARCH" SHA256.sig |
	"$VM" ssh 'rm -rf /tmp/omakase && mkdir /tmp/omakase &&
	    tar -xzf - -C /tmp/omakase &&
	    sh /tmp/omakase/remaster.sh sd1 /tmp/omakase /tmp/omakase/SHA256.sig'

"$VM" stop
trap - EXIT
mv "$OUT.tmp" "$OUT"
echo "built $OUT"
