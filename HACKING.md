# Working on OmakaseBSD

## Layout

    upstream.conf     the OpenBSD release we are based on
    upstream/         release signing key and signed checksum files, per release
    patches/          our changes to the OpenBSD source, one file per commit
    scripts/          host-side tooling (runs on macOS, Linux, OpenBSD)
    build/            builds the install image, with the help of an OpenBSD VM
    ports/            OpenBSD ports we add (Hyprland), see ports/README.md
    test/             QEMU install and boot test
    work/             downloads, unpacked source, VM disks, logs (not tracked)

## Host requirements

`git`, `curl`, `expect`, `python3`, `ssh`, and `qemu` (which provides
`qemu-system-x86_64` and `qemu-img`) for building and testing. `signify` is
optional but recommended: with it, downloads are verified against the release
signature, not just against the checksum files committed here. On macOS:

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

## Building the install image

The build needs OpenBSD tools (`rdsetroot`, `vnconfig`, FFS), so that part
runs in a builder VM. Create it once; it is a stock OpenBSD install made from
the pinned install image:

    build/vm.sh create

Then, with `work/src` set up:

    build/image.sh

writes `work/out/omakasebsd80.img`. It copies the OpenBSD install image, boots
the builder with the copy attached as second disk and runs
`build/remaster.sh` there, which:

- unpacks the ramdisk from the image's ramdisk kernel, replaces the installer
  scripts with the ones from `work/src` (the files that
  `distrib/amd64/ramdisk_cd/list` names with `SCRIPT`), and puts it back;
- makes the image boot that kernel;
- adds OpenBSD's signed `SHA256.sig` to the sets directory, so the installer
  verifies the sets.

The kernel itself and all sets are OpenBSD's binaries, unchanged. This is a
shortcut that works as long as we only change installer scripts: nothing is
compiled. Changing the kernel configuration or the programs in the ramdisk
needs a real build in `distrib/amd64/ramdisk_cd`, which is not set up.

The image has about 400K and the ramdisk about 290K of free space. Adding
firmware will need a larger image, built from scratch rather than by
modifying a copy.

`build/vm.sh start`, `stop` and `ssh` are there to poke around in the
builder by hand.

## Testing

    test/run.sh             # install, then boot
    test/run.sh install
    test/run.sh boot
    test/run.sh upstream

`install` boots the OmakaseBSD image in QEMU, switches to the serial console,
answers the front-end's questions (login name, password, erase confirmation)
and waits for the unattended install onto a fresh 20G disk. `boot` starts the
installed disk, enters the passphrase, logs in as root and checks that `/` is
on a softraid CRYPTO volume.

`upstream` is the baseline: the same checks against the stock OpenBSD install
image, driven by an `autoinstall(8)` response file served over HTTP. Use it
to tell our bugs from upstream behaviour, and when moving to a new release.

Console logs are in `work/test/install.log` and `work/test/boot.log`. To
watch the consoles live, run `test/watch.sh` in a second terminal (on macOS:
`open -a Terminal test/watch.sh`).

Not covered: UEFI boot (the VM boots with BIOS), wifi (it has a wired network
card), the keyboard layout question (not asked on a serial console) and the
disk question (the VM has one disk).

## Moving to a new OpenBSD release

1. Set `OPENBSD_VERSION` in `upstream.conf`.
2. Add `upstream/<version>/openbsd-<rev>-base.pub`, `upstream/<version>/SHA256.sig`
   and `upstream/<version>/amd64/SHA256.sig` from the mirror. Check the key
   against a second source: each release ships the next release's key in
   `/etc/signify/`, and it is in the OpenBSD source tree under `etc/signify/`.
3. Run `scripts/src.sh refresh` if `work/src` has unsaved commits, remove
   `work/src`, then run `scripts/src.sh init`. Patches that no longer apply
   stop `git am`; resolve them in `work/src`, then `refresh`.
4. Remove `work/builder` and run `build/vm.sh create`, so that the builder
   runs the new release.
5. Run `test/run.sh upstream`, then `build/image.sh` and `test/run.sh`.

## Not there yet

- Wifi: bundled firmware and the network question (see README.md).
- A timezone: without a hint the install falls back to UTC.
- Signing the image with our own key.
