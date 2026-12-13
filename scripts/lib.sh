# Shared settings and helpers. Sourced by the other scripts, which set ROOT.

set -eu

. "$ROOT/upstream.conf"

OSREV=$(echo "$OPENBSD_VERSION" | tr -d .)
WORK=${OMAKASE_WORK:-$ROOT/work}
DL=$WORK/dl/$OPENBSD_VERSION
PINNED=$ROOT/upstream/$OPENBSD_VERSION
SRC=$WORK/src

# Host ports for the builder's sshd and for serving response files. The
# defaults are derived from the path of the checkout, so that several
# checkouts (e.g. git worktrees) can build and test on one machine at once.
_h=$(printf %s "$ROOT" | cksum | cut -d' ' -f1)
: "${OMAKASE_SSH_PORT:=$((2200 + _h % 500))}"
: "${OMAKASE_HTTP_PORT:=$((8800 + _h % 500))}"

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

# Print the file names of the bundled firmware packages, as "firmware/<file>".
firmware_files() {
	for _d in $BUNDLED_FIRMWARE; do
		_n=$(sed -n "s/^SHA256 (\($_d-firmware-[^)]*\)) = .*/\1/p" \
		    "$PINNED/firmware/SHA256.sig")
		[ -n "$_n" ] || die "no firmware package for $_d"
		echo "firmware/$_n"
	done
}
