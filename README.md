# Nexus Browser

**Nexus** is a **Chromium-based web browser** for Linux with a custom neon HUD
interface (holographic new tab page, HUD styling). It is built on top of the
open-source [Chromium](https://www.chromium.org/) project.

> Nexus is **not** a Google product and is not affiliated with or endorsed by
> Google. Chromium is a trademark of Google LLC.

## About

- Engine: Chromium (Blink + V8), pinned version in `CHROMIUM_VERSION`
- Platform: Linux (x64), distributed as a `.deb` package
- Updates: only from this repository's
  [GitHub Releases](https://github.com/mahfuz0712/nexus-browser/releases).
  Nexus never updates from Google's servers. Chromium upgrades are merged
  manually by the developer.

## How it is built

This repository does **not** contain a copy of the Chromium source tree. It
contains only Nexus-specific code (branding, new tab page, packaging, build
scripts). During the GitHub Actions build, the pinned Chromium version is
fetched from the official Chromium repository, the Nexus overlay is applied,
and a `.deb` is produced.

Run the workflow **Build Nexus (Linux .deb)** from the Actions tab. The
Chromium build is split into several stages (each stage resumes where the
previous one stopped). The finished `.deb` appears as the artifact
`nexus-browser-deb`.

## Install

```bash
sudo apt install ./nexus-browser_1.0.0_amd64.deb
```

## Upgrading Chromium

1. Edit `CHROMIUM_VERSION`
2. Check that `scripts/apply-overlay.sh` and `build/args.gn` still work
3. Bump `NEXUS_VERSION`, run the build workflow, publish a new Release

## Developer

**Mohammad Mahfuz Rahman**
GitHub: [@mahfuz0712](https://github.com/mahfuz0712)
Portfolio: https://portfolio-mahfuz0712.vercel.app

## License

Nexus-specific code: choose and add your license here.
Chromium is licensed under the BSD-3-Clause license and other open source
licenses; the Chromium license text is shipped inside the package at
`/usr/share/doc/nexus-browser/LICENSE.chromium`.
