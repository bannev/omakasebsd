#!/bin/sh
#
# Publish the packages of our own ports to the public package repository,
# which GitHub Pages serves as http://pkg.omakasebsd.org/ (no certificate
# yet; pkg_add(1) checks the signatures).
#
# usage: pkg-publish.sh [-n | -p]
#
#   -n  build the site in work/pkg-site and stop, without pushing
#   -p  push the site that -n built in work/pkg-site, as it is; this needs
#       no key and runs anywhere with git, e.g. where the build machine
#       has no write access to the repository
#
# Without -p it runs on an OmakaseBSD machine. The packages are taken from
# work/packages/<arch>/ours/, where "scripts/ports.sh build" puts them, for
# every architecture that has any, and signed with our package key. The
# site mirrors the layout of an OpenBSD mirror:
#
#   <release>/packages/<arch>/*.tgz
#   <release>/packages/<arch>/index.html   the listing pkg_add(1) reads
#   <release>/packages/<arch>/SHA256
#   omakasebsd-<rel>-pkg.pub               the key they are signed with
#
# so that this works on a system that has the key in /etc/signify/:
#
#   PKG_PATH=http://pkg.omakasebsd.org/%v/packages/%a/:installpath
#
# <arch> is the name pkg_add(1) puts in for %a, arch -s: aarch64 for the
# packages of work/packages/arm64/.
#
# Each architecture is built on its own machine, so the site starts from
# the published one ($PKG_SRC, read without a key) and only the
# architectures that have packages here are replaced; the others, and other
# releases, are kept as they are. PKG_SRC= starts from an empty site.
#
# The secret key is $PKG_KEY, by default
# ~/.config/omakasebsd/omakasebsd-<rel>-pkg.sec; it is never in a
# repository. pkg_sign(1) signs with it in place. Packages are signed only
# on the build machines.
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
PKG_SRC=${PKG_SRC-https://github.com/omakasebsd/pkg.git}
PKG_HOST=${PKG_HOST:-pkg.omakasebsd.org}
SITE=$ROOT/work/pkg-site
KEYNAME=omakasebsd-$(echo "$OPENBSD_VERSION" | tr -d .)-pkg
PKG_KEY=${PKG_KEY:-$HOME/.config/omakasebsd/$KEYNAME.sec}
PUBKEY=$ROOT/signify/$KEYNAME.pub

mode=publish
case ${1-} in
-n)	mode=build ;;
-p)	mode=push ;;
'')	;;
*)	echo "usage: pkg-publish.sh [-n | -p]" >&2; exit 1 ;;
esac

push() {
	cd "$SITE"
	rm -rf .git
	git init -q -b main
	git add -A
	git -c user.name="OmakaseBSD" -c user.email="pkg@omakasebsd.org" \
	    commit -q -m "Publish packages"
	git push --force "$PKG_REPO" main
	rm -rf "$SITE/.git"
	echo "published to http://$PKG_HOST/"
}

if [ $mode = push ]; then
	[ -f "$SITE/index.html" ] && [ -f "$SITE/CNAME" ] ||
		{ echo "no site in $SITE, build it with -n first" >&2; exit 1; }
	push
	exit 0
fi

[ "$(uname -s)" = OpenBSD ] ||
	{ echo "this runs on an OmakaseBSD machine, not on $(uname -s)" >&2; exit 1; }

[ -f "$PKG_KEY" ] || { echo "no signing key $PKG_KEY" >&2; exit 1; }
[ -f "$PUBKEY" ] || { echo "no public key $PUBKEY" >&2; exit 1; }

sign() {	# sign srcdir dstdir: sign every package of srcdir into dstdir
	pkg_sign -s signify2 -s "$PKG_KEY" -o "$2" -S "$1"
}

page() {	# page title: HTML head on stdout
	printf '<!doctype html><meta charset="utf-8"><title>%s</title>\n' "$1"
	printf '<h1>%s</h1>\n' "$1"
}

pkgarch() {	# pkgarch machine: the name of its package directory, arch -s
	case $1 in
	arm64)		echo aarch64 ;;
	loongson)	echo mips64el ;;
	macppc)		echo powerpc ;;
	octeon)		echo mips64 ;;
	*)		echo "$1" ;;
	esac
}

rm -rf "$SITE"
if [ -n "$PKG_SRC" ]; then
	git clone -q --depth 1 "$PKG_SRC" "$SITE"
	rm -rf "$SITE/.git"
else
	mkdir -p "$SITE"
fi
: >"$SITE/.nojekyll"
echo "$PKG_HOST" >"$SITE/CNAME"
cp "$PUBKEY" "$SITE/"

archs=
for _o in "$ROOT"/work/packages/*/ours; do
	ls "$_o"/*.tgz >/dev/null 2>&1 || continue
	_a=$(pkgarch "$(basename "$(dirname "$_o")")")
	archs="$archs $_a"
	_d=$SITE/$OPENBSD_VERSION/packages/$_a
	rm -rf "$_d"
	mkdir -p "$_d"
	sign "$_o" "$_d"
	[ "$(ls "$_o" | wc -l)" -eq "$(ls "$_d" | wc -l)" ] ||
		{ echo "signing $_a failed" >&2; exit 1; }
	(
		cd "$_d"
		sha256 -- *.tgz >SHA256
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

# Every architecture of every release on the site, the kept ones too.
{
	page "OmakaseBSD packages"
	echo '<p>Packages of the ports OmakaseBSD adds to OpenBSD.</p>'
	echo "<pre>PKG_PATH=http://$PKG_HOST/%v/packages/%a/:installpath</pre>"
	echo "<p>They are signed with <a href=\"$KEYNAME.pub\">$KEYNAME.pub</a>,"
	echo 'which belongs in <code>/etc/signify/</code>.</p>'
	echo '<ul>'
	(cd "$SITE" && ls -d */packages/*/) | sort | while read -r _p; do
		printf '<li><a href="%s">%s</a></li>\n' "$_p" "$_p"
	done
	echo '</ul>'
} >"$SITE/index.html"

# GitHub refuses a file over 100 MB (195312 blocks of 512 bytes).
_big=$(find "$SITE" -type f -size +195312)
[ -z "$_big" ] || { echo "over GitHub's 100 MB limit: $_big" >&2; exit 1; }

du -sh "$SITE"
echo "replaced:$archs"
find "$SITE" -name '*.tgz' | sed "s|^$SITE/||" | sort

if [ $mode = build ]; then
	echo "site built in $SITE, not pushed"
	exit 0
fi

push
