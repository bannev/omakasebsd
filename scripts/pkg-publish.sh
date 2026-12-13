#!/bin/sh
#
# Publish the packages of our own ports to the public package repository,
# which GitHub Pages serves as https://pkg.omakasebsd.org/.
#
# usage: pkg-publish.sh [-n]
#
#   -n  build the site in work/pkg-site and stop, without pushing
#
# The packages are taken from work/packages/<arch>/ours/, where
# "scripts/portvm.sh packages" puts them, for every architecture that has
# any. The site mirrors the layout of an OpenBSD mirror:
#
#   <release>/packages/<arch>/*.tgz
#   <release>/packages/<arch>/index.html   the listing pkg_add(1) reads
#   <release>/packages/<arch>/SHA256
#
# so that this works on an installed system:
#
#   PKG_PATH=https://pkg.omakasebsd.org/%v/packages/%a/:installpath
#
# The repository holds one commit: every publish replaces it, because the
# history of binary packages is of no use and would only grow.

set -e

ROOT=$(cd "$(dirname "$0")/.." && pwd)
for _d in "$ROOT" "$ROOT/../../.."; do
	[ -f "$_d/upstream.conf" ] && CONF=$_d && break
done
[ -n "${CONF-}" ] || { echo "upstream.conf not found" >&2; exit 1; }
. "$CONF/upstream.conf"

PKG_REPO=${PKG_REPO:-git@github.com:omakasebsd/pkg.git}
PKG_HOST=${PKG_HOST:-pkg.omakasebsd.org}
SITE=$ROOT/work/pkg-site

push=1
[ "${1-}" = -n ] && push=0

rm -rf "$SITE"
mkdir -p "$SITE"
: >"$SITE/.nojekyll"
echo "$PKG_HOST" >"$SITE/CNAME"

page() {	# page title: HTML head on stdout
	printf '<!doctype html><meta charset="utf-8"><title>%s</title>\n' "$1"
	printf '<h1>%s</h1>\n' "$1"
}

archs=
for _o in "$ROOT"/work/packages/*/ours; do
	ls "$_o"/*.tgz >/dev/null 2>&1 || continue
	_a=$(basename "$(dirname "$_o")")
	archs="$archs $_a"
	_d=$SITE/$OPENBSD_VERSION/packages/$_a
	mkdir -p "$_d"
	cp "$_o"/*.tgz "$_d/"
	(
		cd "$_d"
		shasum -a 256 -- *.tgz |
		    awk '{ print "SHA256 (" $2 ") = " $1 }' >SHA256
		# pkg_add takes the package names from the links.
		{
			page "OmakaseBSD packages: $OPENBSD_VERSION/$_a"
			echo '<pre>'
			for _f in *.tgz; do
				printf '<a href="%s">%s</a>\n' "$_f" "$_f"
			done
			echo '<a href="SHA256">SHA256</a>'
			echo '</pre>'
		} >index.html
	)
done
[ -n "$archs" ] || { echo "no packages in work/packages/*/ours" >&2; exit 1; }

{
	page "OmakaseBSD packages"
	echo '<p>Packages of the ports OmakaseBSD adds to OpenBSD.</p>'
	echo "<pre>PKG_PATH=https://$PKG_HOST/%v/packages/%a/:installpath</pre>"
	echo '<ul>'
	for _a in $archs; do
		_p=$OPENBSD_VERSION/packages/$_a/
		printf '<li><a href="%s">%s</a></li>\n' "$_p" "$_p"
	done
	echo '</ul>'
} >"$SITE/index.html"

du -sh "$SITE"
find "$SITE" -name '*.tgz' | sed "s|^$SITE/||" | sort

if [ $push = 0 ]; then
	echo "site built in $SITE, not pushed"
	exit 0
fi

cd "$SITE"
git init -q -b main
git add -A
git -c user.name="OmakaseBSD" -c user.email="pkg@omakasebsd.org" \
    commit -q -m "Publish packages"
git push --force "$PKG_REPO" main
rm -rf "$SITE/.git"
echo "published to https://$PKG_HOST/"
