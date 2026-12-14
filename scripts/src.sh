#!/bin/sh
#
# Manage the patched installer source in work/src.
#
# usage: src.sh init | refresh | status
#
#   init     Unpack distrib/ from the pinned release source into work/src,
#            commit it as the tag "upstream" and apply patches/ on top, one
#            commit per patch.
#   refresh  Regenerate patches/ from the commits on top of "upstream".
#   status   Show the commits on top of "upstream".
#
# work/src is a scratch git repository. Edit and commit there, then run
# "refresh" and commit the changed patches/ in this repository.

ROOT=$(cd "$(dirname "$0")/.." && pwd)
. "$ROOT/scripts/lib.sh"

# The part of the OpenBSD source tree we patch.
SUBTREE=distrib

src_git() {
	git -C "$SRC" "$@"
}

init() {
	[ -e "$SRC" ] && die "$SRC exists; remove it to start over" \
	    "(run 'refresh' first if it has commits you want to keep)"

	"$ROOT/scripts/fetch.sh" src.tar.gz

	mkdir -p "$SRC"
	# OpenBSD's tar(1) has no --exclude.
	tar -xzf "$DL/src.tar.gz" -C "$SRC" "$SUBTREE"
	find "$SRC" -type d -name CVS -prune -exec rm -rf {} +

	git init -q -b main "$SRC"
	src_git add -A
	GIT_AUTHOR_DATE='2000-01-01T00:00:00Z' \
	GIT_COMMITTER_DATE='2000-01-01T00:00:00Z' \
	src_git -c user.name=OpenBSD -c user.email=upstream@invalid \
	    commit -q -m "OpenBSD $OPENBSD_VERSION $SUBTREE/"
	src_git tag upstream

	set -- "$ROOT"/patches/*.patch
	if [ -f "$1" ]; then
		# git am needs a committer; the patches keep their authors.
		if [ -n "$(src_git config user.name)" ]; then
			src_git am -q "$@"
		else
			src_git -c user.name=OmakaseBSD \
			    -c user.email=build@invalid am -q "$@"
		fi
	fi
	status
}

refresh() {
	[ -d "$SRC/.git" ] || die "$SRC does not exist; run 'init' first"
	[ -z "$(src_git status --porcelain)" ] ||
		die "uncommitted changes in $SRC; commit them first"

	rm -f "$ROOT"/patches/*.patch
	src_git format-patch -q --zero-commit --no-signature -N \
	    -o "$ROOT/patches" upstream..HEAD
	ls "$ROOT/patches"
}

status() {
	[ -d "$SRC/.git" ] || die "$SRC does not exist; run 'init' first"
	echo "$SRC: OpenBSD $OPENBSD_VERSION plus" \
	    "$(src_git rev-list --count upstream..HEAD) patch(es)"
	src_git log --oneline upstream..HEAD
}

case ${1-} in
init|refresh|status)	"$1";;
*)			die "usage: src.sh init | refresh | status";;
esac
