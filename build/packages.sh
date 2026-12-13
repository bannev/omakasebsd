#!/bin/sh
#
# Collect the packages that are bundled on the install image, in
# work/packages/<arch>/: those named by BUNDLED_PACKAGES in upstream.conf and
# everything they depend on.
#
# usage: packages.sh
#
# Packages of our own ports must already be in work/packages/<arch>/ours/;
# they come from the ports VM (see ports/README.md). The others are fetched
# from the OpenBSD mirror by pkg_add(1) on the builder VM, which checks their
# signatures and resolves the dependencies: the packages are installed on
# the builder with a download cache, and the cache is what we keep, in
# work/packages/<arch>/deps/.

ROOT=$(cd "$(dirname "$0")/.." && pwd)
. "$ROOT/scripts/lib.sh"

P=$WORK/packages/$OPENBSD_ARCH
VM=$ROOT/build/vm.sh

ls "$P"/ours/*.tgz >/dev/null 2>&1 || die "no packages in $P/ours"

"$VM" start
trap '"$VM" stop' EXIT

# Start from a builder without packages, so that every dependency is
# downloaded and lands in the cache.
tar -cf - -C "$P/ours" . | "$VM" ssh "
	set -e
	pkg_delete -cIX >/dev/null 2>&1 || true
	rm -rf /home/ours /home/pkgcache
	mkdir /home/ours /home/pkgcache
	tar -xf - -C /home/ours
	PKG_CACHE=/home/pkgcache \
	PKG_PATH=/home/ours/:\$(cat /etc/installurl)/$OPENBSD_VERSION/packages/$OPENBSD_ARCH/ \
	    pkg_add -D unsigned -I -x $(echo $BUNDLED_PACKAGES)"

rm -rf "$P/deps.tmp"
mkdir "$P/deps.tmp"
"$VM" ssh 'tar -cf - -C /home/pkgcache .' | tar -xf - -C "$P/deps.tmp"
rm -rf "$P/deps"
mv "$P/deps.tmp" "$P/deps"

"$VM" stop
trap - EXIT
echo "$(ls "$P/deps" | wc -l | tr -d ' ') packages in $P/deps"
