# Shared settings and helpers. Sourced by the other scripts, which set ROOT.

set -eu

. "$ROOT/upstream.conf"

OSREV=$(echo "$OPENBSD_VERSION" | tr -d .)
WORK=${OMAKASE_WORK:-$ROOT/work}
DL=$WORK/dl/$OPENBSD_VERSION
PINNED=$ROOT/upstream/$OPENBSD_VERSION
SRC=$WORK/src

die() {
	echo "${0##*/}: $*" >&2
	exit 1
}

# Print the SHA256 hash of file $1.
sha256_of() {
	if command -v sha256 >/dev/null 2>&1; then
		sha256 -q "$1"
	elif command -v sha256sum >/dev/null 2>&1; then
		sha256sum "$1" | cut -d' ' -f1
	else
		shasum -a 256 "$1" | cut -d' ' -f1
	fi
}

# Print the hash recorded for file $2 in the signed checksum file $1.
pinned_hash() {
	sed -n "s/^SHA256 ($2) = //p" "$1"
}
