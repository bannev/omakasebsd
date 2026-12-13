# Patch stack

Our changes to the OpenBSD source, as one `git format-patch` file per commit,
applied in file name order on top of the release named in `../upstream.conf`.
Paths are relative to the top of the OpenBSD source tree (`/usr/src`).

Do not edit these files by hand. Work in `work/src` and regenerate them:

    scripts/src.sh init       # unpack upstream, apply the stack
    cd work/src               # edit, git commit (or rebase to reorder/squash)
    scripts/src.sh refresh    # rewrite patches/ from the commits

The stack is empty so far.
