#!/bin/sh
#
# Download OpenBSD release files into work/dl/ and verify them.
#
# usage: fetch.sh file ...
#
# Files are named relative to the release directory on the mirror, e.g.
# "src.tar.gz" or "amd64/install80.img". Firmware packages, which live on a
# separate mirror and are signed with a separate key, are named
# "firmware/<package file>".
#
# Every file is checked against the signed checksum files committed under
# upstream/<version>/. If signify(1) is installed, the signatures of those
# checksum files are verified too, with the committed release key.

ROOT=$(cd "$(dirname "$0")/.." && pwd)
. "$ROOT/scripts/lib.sh"

[ $# -gt 0 ] || die "usage: fetch.sh file ..."

SIGNIFY=
for _s in signify signify-openbsd; do
	command -v $_s >/dev/null 2>&1 && SIGNIFY=$_s && break
done

# Verify the signature of the committed checksum file $1 with the committed
# key named $2 ("base" or "fw").
verify_sig() {
	if [ -z "$SIGNIFY" ]; then
		echo "warning: signify not found, trusting committed ${1#$ROOT/}" >&2
		return
	fi
	$SIGNIFY -V -e -q -p "$PINNED/openbsd-$OSREV-$2.pub" -x "$1" \
	    -m /dev/null || die "bad signature on $1"
}

for _f; do
	_dir=$(dirname "$_f")
	_name=$(basename "$_f")
	_sig=$PINNED/$_dir/SHA256.sig
	[ "$_dir" = . ] && _sig=$PINNED/SHA256.sig
	[ -f "$_sig" ] || die "no checksum file for $_f"
	_key=base
	_url=$OPENBSD_MIRROR/$OPENBSD_VERSION/$_f
	if [ "$_dir" = firmware ]; then
		_key=fw
		_url=$OPENBSD_FIRMWARE_MIRROR/$OPENBSD_VERSION/$_name
	fi
	verify_sig "$_sig" $_key

	_want=$(pinned_hash "$_sig" "$_name")
	[ -n "$_want" ] || die "$_f is not listed in ${_sig#$ROOT/}"
	# The firmware checksum file has base64 hashes rather than hex ones.
	case $_want in
	*=)	_want=$(echo "$_want" | openssl base64 -d | od -An -tx1 |
		    tr -d ' \n');;
	esac

	_out=$DL/$_f
	if [ -f "$_out" ] && [ "$(sha256_of "$_out")" = "$_want" ]; then
		echo "$_f: ok (cached)"
		continue
	fi

	mkdir -p "$DL/$_dir"
	echo "$_f: downloading"
	_progress=-sS
	[ -t 2 ] && _progress=--progress-bar
	curl -fL $_progress -o "$_out.part" \
	    "$_url"
	_got=$(sha256_of "$_out.part")
	if [ "$_got" != "$_want" ]; then
		rm -f "$_out.part"
		die "$_f: checksum mismatch (got $_got, want $_want)"
	fi
	mv "$_out.part" "$_out"
	echo "$_f: ok"
done
