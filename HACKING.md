# Working on OmakaseBSD

## Layout

    upstream.conf     the OpenBSD release we are based on
    upstream/         release signing key and signed checksum files, per release
    patches/          our changes to the OpenBSD source, one file per commit
    scripts/          host-side tooling (runs on macOS, Linux, OpenBSD)
    test/             QEMU install and boot test
    work/             downloads, unpacked source, VM disks, logs (not tracked)

## Host requirements

`git`, `curl`, `expect`, `python3`, and for the tests `qemu` (which provides
`qemu-system-x86_64` and `qemu-img`). `signify` is optional but recommended:
with it, downloads are verified against the release signature, not just
against the checksum files committed here. On macOS:

    brew install qemu signify-osx

## Upstream files

    scripts/fetch.sh src.tar.gz amd64/install80.img

downloads release files into `work/dl/` and verifies them. Files are named
relative to the release directory on the mirror. Only files listed in the
committed `upstream/<version>/**/SHA256.sig` can be fetched.

## The patch stack

    scripts/src.sh init

unpacks `distrib/` from the release source into `work/src`, a scratch git
repository, tags it `upstream` and applies `patches/` on top, one commit per
patch. To change the installer:

    cd work/src
    # edit, git commit; git rebase -i upstream to reorder, squash or reword
    cd ../..
    scripts/src.sh refresh      # rewrite patches/ from the commits
    git add patches && git commit

`work/src` is disposable; `patches/` is the source of truth. `src.sh init`
refuses to overwrite an existing `work/src`, so run `refresh` before removing
it.

## Testing

    test/run.sh             # install, then boot
    test/run.sh install
    test/run.sh boot

`install` boots the install image in QEMU, switches to the serial console and
runs an unattended install with full disk encryption onto a fresh 20G disk.
The answers come from an `autoinstall(8)` response file that the script
generates and serves to the VM over HTTP. `boot` starts the installed disk,
enters the passphrase, logs in as root and checks that `/` is on a softraid
CRYPTO volume.

By default the pinned upstream `installXX.img` is tested. Set `OMAKASE_IMAGE`
to test another image. Console logs are in `work/test/install.log` and
`work/test/boot.log`. To watch the console live, run `test/watch.sh` in a
second terminal (on macOS: `open -a Terminal test/watch.sh`).

The test VM boots with BIOS, not UEFI, and has a wired network card. UEFI
boot and wifi are not covered.

## Moving to a new OpenBSD release

1. Set `OPENBSD_VERSION` in `upstream.conf`.
2. Add `upstream/<version>/openbsd-<rev>-base.pub`, `upstream/<version>/SHA256.sig`
   and `upstream/<version>/amd64/SHA256.sig` from the mirror. Check the key
   against a second source: each release ships the next release's key in
   `/etc/signify/`, and it is in the OpenBSD source tree under `etc/signify/`.
3. Run `scripts/src.sh refresh` if `work/src` has unsaved commits, remove
   `work/src`, then run `scripts/src.sh init`. Patches that no longer apply
   stop `git am`; resolve them in `work/src`, then `refresh`.
4. Run `test/run.sh`.

## Not there yet

- Building our own ramdisk and install image. That has to happen on
  OpenBSD/amd64; the plan is to do it in a VM created by the test harness.
- The installer front-end and bundled wifi firmware (see README.md).
