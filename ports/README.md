# Ports

OpenBSD ports that OmakaseBSD needs and the OpenBSD ports tree does not have.
So far that is Hyprland and the libraries it is built from.

| Port | Version | What it is |
| --- | --- | --- |
| `devel/glaze` | 7.2.0 | JSON library, header only, build dependency |
| `wayland/hyprwayland-scanner` | 0.4.6 | protocol code generator, build dependency |
| `wayland/hyprland-protocols` | 0.8.0 | protocol definitions, build dependency |
| `wayland/hyprutils` | 0.14.5 | shared utility library |
| `wayland/hyprlang` | 0.6.8 | configuration language library |
| `wayland/hyprcursor` | 0.1.14 | cursor themes |
| `wayland/hyprgraphics` | 0.8.0 | image loading |
| `wayland/hyprwire` | 0.3.1 | IPC library used by `hyprctl` |
| `wayland/aquamarine` | 0.16.0 | backend: DRM/KMS, libinput, libseat |
| `wayland/hyprland` | 0.57.2 | the compositor |

Everything else Hyprland needs is in the OpenBSD 8.0 ports tree already.

## Status

- All ten ports build, package and install on OpenBSD 8.0/arm64 with the base
  compiler, from unmodified upstream sources: there are no `patches/`.
  `portcheck` is clean. `port-lib-depends-check` is clean except for one
  complaint on `wayland/hyprland` that `libinotify` is "not reachable";
  the library lives in its own directory, the binary has the run path for
  it and loads it.
- `Hyprland` starts, reads its configuration, opens a seat through `seatd`,
  finds the keyboards and mice through `libinput-openbsd`, and then stops
  because the build VM has no graphics device: QEMU offers none that OpenBSD
  has a DRM driver for. **It has not drawn a frame yet.** That needs a
  machine with an Intel or AMD GPU.
- Not built on amd64 yet. The ports have nothing architecture-specific in
  them, but that is an expectation, not a test result.

## Known gaps

- **Monitor hotplug.** aquamarine learns about plugged and unplugged displays
  from udev "change" events. `libudev-openbsd` does not send those for DRM
  devices; OpenBSD's wlroots port adds a `kqueue(2)` `EVFILT_DEVICE` watch on
  the DRM file descriptor instead (`wayland/wlroots/*/patches/
  patch-backend_drm_backend_c`). aquamarine will need the same. Not written
  yet, because it cannot be tested without hardware.
- **hyprpm** (the plugin manager) is switched off (`-DNO_HYPRPM=ON`). It
  compiles plugins on the user's machine against the Hyprland headers and has
  not been looked at.
- The version string says "commit unknown": the build is from a release
  tarball, not a git checkout.

## Building

The ports are built in an OpenBSD VM, see `scripts/portvm.sh`:

    scripts/portvm.sh install     # once: unattended OpenBSD install, ~5 minutes
    scripts/portvm.sh start
    scripts/portvm.sh push        # copies ports/ to /usr/ports/mystuff

The VM runs the host's architecture where the host can virtualize it (arm64
on an Apple Silicon Mac), because an emulated amd64 VM is far too slow to
compile C++. Set `PORTVM_ARCH=amd64` to force amd64.

In the VM, once: unpack the ports tree of the release into `/usr/ports`
(`ports.tar.gz` from the mirror, check it with `signify -C -p
/etc/signify/openbsd-80-base.pub -x SHA256.sig ports.tar.gz`), and put the
build directories on `/home`, which is the only partition with room:

    # /etc/mk.conf
    WRKOBJDIR=/home/pobj
    DISTDIR=/home/distfiles
    PACKAGE_REPOSITORY=/home/packages
    MAKE_JOBS=8

Then build in dependency order, which is the order of the table above:

    cd /usr/ports/mystuff/wayland/hyprland && make install

`make install` builds and installs the other nine as dependencies. Packages
end up in `/home/packages/<arch>/all/`. The Hyprland build itself takes about
five minutes with eight jobs.

After changing a port in the VM, `scripts/portvm.sh pull` copies
`/usr/ports/mystuff` back into `ports/`.

## Trying it on real hardware

    pkg_add ./hyprland-0.57.2.tgz    # with the other packages next to it
    rcctl enable seatd && rcctl start seatd
    usermod -G _seatd <user>
    export XDG_RUNTIME_DIR=/tmp/run-$(id -u); mkdir -m 700 -p $XDG_RUNTIME_DIR
    start-hyprland

Log in on the console (not in X) first. The log is in
`$XDG_RUNTIME_DIR/hypr/*/hyprland.log`; set
`hl.config({ debug = { disable_logs = false } })` in
`~/.config/hypr/hyprland.lua` to get all of it.
