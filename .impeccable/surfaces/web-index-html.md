---
version: 1
slug: "web-index-html"
primary_target: "web/index.html"
related_targets: []
---

# Surface: web/index.html — OmakaseBSD landing

Mode: Persuade. Audience: curious tinkerers (Linux/Omarchy users, privacy nerds) who admire OpenBSD but never installed it. Job: understand OmakaseBSD is OpenBSD made into a finished, secure-by-default, AI-ready desktop; see 0.1 (the installer) is where it starts; follow the build. No downloads exist yet: never offer an image, checksum or key.

## Direction contract

THESIS: The site is one live session of `/etc/omakase.conf` projected on an algorave stage: the whole distribution is a config the chef already wrote, and the visitor edits lines that apply on the next cycle. Refuses the distro default of split hero + terminal screenshot + three feature cards.

OWN-WORLD: Projector black ground, buffer-gray panes, phosphor green for live/true, syntax magenta for keys and the second headline line, flash amber only for a pending change. One mono family at stage scale (Martian Mono, wide + heavy for display, normal width for body), self-hosted. Line-numbered buffers, x . o pattern lanes with bar meters, hairline magenta grid rules, a cycle/BPM status strip. Man-page section names (NAME, DESCRIPTION, CAVEATS, BUGS, SEE ALSO) as section labels. An original ASCII fugu that puffs on the beat.

STORY: Visitor reads "OpenBSD. Chef's choice.", edits a value in the config and watches it flash amber then apply (encryption refuses `no`: "chef says no"), scans the menu of defaults as pattern lanes marked shipping / in progress / planned, reads the 0.1 installer's four questions, the CAVEATS on AI vs upstream, the roadmap, and clicks Follow the build.

FIRST VIEWPORT: Top bar: wordmark `omakasebsd {•`, live status (cycle, base openbsd 8.0, amd64, v0.1 in progress), man-section nav, outlined "follow the build →". Left 55%: two-line display headline ~120px (green / magenta), one-sentence subline, solid green primary "follow the build →" plus text "read the menu ▸". Right 45%: the editable `/etc/omakase.conf` buffer with line numbers and a pulsing cursor line, status strip RUNNING · CYCLE · BPM beneath. Bottom edge: the top of the pattern-lane band peeks in.

FORM: Algorave Floor (catalog challenger medium-native-algorave-source-floor, chosen by the user over the assigned direction); seed: seed:51e0142dddf43f88. Signature interaction: editable config values with amber pending → apply on the cycle boundary, shared clock driving cursor, lane meters and the fugu. Motion grammar: everything steps on the beat (no easing curves); reduced motion freezes the clock and applies edits instantly. Optional Web Audio click track, off by default.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance

## Constraints
- Static files only in web/, deployed to omakasebsd/omakasebsd.github.io. No third-party requests (fonts self-hosted, no analytics).
- Demonstration content (installer session) labeled illustrative. Roadmap items labeled planned. No invented numbers, testers, packages or harness names.
- Not affiliated with the OpenBSD project; no OpenBSD logo/Puffy artwork.
