<div align="center">

# fr0stb1rd-aur

**AUR packages maintained by [fr0stb1rd](https://aur.archlinux.org/packages?K=fr0stb1rd&SeB=m), kept up to date automatically.**

[![AUR maintainer](https://img.shields.io/badge/AUR-fr0stb1rd-1793d1?logo=archlinux&logoColor=white)](https://aur.archlinux.org/packages?K=fr0stb1rd&SeB=m)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

</div>

This repository is the single source of truth for every AUR package I maintain.
A scheduled GitHub Actions workflow checks upstream for new releases, updates the
`PKGBUILD`, and pushes the result to the AUR, so packages stay current without
manual work.

## Packages

Install any of them with your AUR helper, for example `yay -S <package>` or `paru -S <package>`.

| Package | Description | Upstream | AUR |
| --- | --- | --- | --- |
| [`cwtch-bin`](https://aur.archlinux.org/packages/cwtch-bin) | Decentralized, privacy-preserving messaging client | [cwtch.im](https://cwtch.im) | ![AUR](https://img.shields.io/aur/version/cwtch-bin?label=) |
| [`jadx-bin`](https://aur.archlinux.org/packages/jadx-bin) | Dex/APK to Java decompiler (CLI and GUI) | [skylot/jadx](https://github.com/skylot/jadx) | ![AUR](https://img.shields.io/aur/version/jadx-bin?label=) |
| [`jubbio-bin`](https://aur.archlinux.org/packages/jubbio-bin) | Desktop client for the Jubbio chat and voice platform | [jubbio/jubbio](https://github.com/jubbio/jubbio) | ![AUR](https://img.shields.io/aur/version/jubbio-bin?label=) |
| [`nchat-bin`](https://aur.archlinux.org/packages/nchat-bin) | Terminal messaging client (Telegram, WhatsApp, Signal) | [d99kris/nchat](https://github.com/d99kris/nchat) | ![AUR](https://img.shields.io/aur/version/nchat-bin?label=) |
| [`nmail-bin`](https://aur.archlinux.org/packages/nmail-bin) | Terminal email client (IMAP/SMTP) | [d99kris/nmail](https://github.com/d99kris/nmail) | ![AUR](https://img.shields.io/aur/version/nmail-bin?label=) |
| [`oget`](https://aur.archlinux.org/packages/oget) | Ollama model direct downloader and offline installer | [fr0stb1rd/oget](https://github.com/fr0stb1rd/oget) | ![AUR](https://img.shields.io/aur/version/oget?label=) |
| [`open-suite-bin`](https://aur.archlinux.org/packages/open-suite-bin) | Intercepting proxy and web app security testing suite | [scottsturrock/open-suite](https://github.com/scottsturrock/open-suite) | ![AUR](https://img.shields.io/aur/version/open-suite-bin?label=) |
| [`openhack-bin`](https://aur.archlinux.org/packages/openhack-bin) | Local AI security scanner for source code and authorized web app pentests | [openhackai/OpenHack](https://github.com/openhackai/OpenHack) | ![AUR](https://img.shields.io/aur/version/openhack-bin?label=) |
| [`pdf-metadata-editor-bin`](https://aur.archlinux.org/packages/pdf-metadata-editor-bin) | Desktop app for viewing and editing PDF metadata | [zaro/pdf-metadata-editor](https://github.com/zaro/pdf-metadata-editor) | ![AUR](https://img.shields.io/aur/version/pdf-metadata-editor-bin?label=) |
| [`pentestcode-bin`](https://aur.archlinux.org/packages/pentestcode-bin) | AI-powered autonomous penetration testing agent | [s0ld13rr/pentestcode](https://github.com/s0ld13rr/pentestcode) | ![AUR](https://img.shields.io/aur/version/pentestcode-bin?label=) |
| [`ratiomaster.net-bin`](https://aur.archlinux.org/packages/ratiomaster.net-bin) | BitTorrent upload/download ratio faker | [NikolayIT/RatioMaster.NET](https://github.com/NikolayIT/RatioMaster.NET) | ![AUR](https://img.shields.io/aur/version/ratiomaster.net-bin?label=) |
| [`rustatio-bin`](https://aur.archlinux.org/packages/rustatio-bin) | Cross-platform BitTorrent ratio management tool | [takitsu21/rustatio](https://github.com/takitsu21/rustatio) | ![AUR](https://img.shields.io/aur/version/rustatio-bin?label=) |
| [`ruvio-bin`](https://aur.archlinux.org/packages/ruvio-bin) | Redis-compatible (RESP2) key-value server written in Rust | [salihcantekin/ruvio](https://github.com/salihcantekin/ruvio) | ![AUR](https://img.shields.io/aur/version/ruvio-bin?label=) |
| [`silkroad-linux-runtime-bin`](https://aur.archlinux.org/packages/silkroad-linux-runtime-bin) | Silkroad Online compatibility layer and native launcher | [leylabuyuk/silkroad-linux-runtime](https://github.com/leylabuyuk/silkroad-linux-runtime) | ![AUR](https://img.shields.io/aur/version/silkroad-linux-runtime-bin?label=) |
| [`subtitle-deduplicator`](https://aur.archlinux.org/packages/subtitle-deduplicator) | Removes duplicate entries from auto-generated SRT subtitles | [fr0stb1rd/subtitle-deduplicator](https://github.com/fr0stb1rd/subtitle-deduplicator) | ![AUR](https://img.shields.io/aur/version/subtitle-deduplicator?label=) |
| [`untrunc-bin`](https://aur.archlinux.org/packages/untrunc-bin) | Restores damaged (truncated) mp4, m4v, mov and 3gp videos | [leylabuyuk/untrunc-linux-builds](https://github.com/leylabuyuk/untrunc-linux-builds) | ![AUR](https://img.shields.io/aur/version/untrunc-bin?label=) |

Most `-bin` packages repackage the upstream project's official prebuilt releases.
Each package keeps the license of the software it ships.

## How it works

Every day at 05:17 UTC (and on demand), the workflow processes each directory under `src/`:

```mermaid
flowchart LR
    A[Schedule / manual run] --> B[nvchecker:<br/>latest upstream version]
    B --> C{Newer than<br/>pkgver?}
    C -- yes --> D[Bump pkgver, pkgrel=1,<br/>updpkgsums]
    C -- no --> E
    D --> E[makepkg --printsrcinfo]
    E --> F[Push to AUR]
    F --> G[Commit to this repo]
```

1. Finds the latest upstream version using the package's `.nvchecker.toml`.
2. If it is **newer** than `pkgver` in the `PKGBUILD`: bumps `pkgver`, resets `pkgrel=1`, and refreshes checksums with `updpkgsums`.
3. Regenerates `.SRCINFO` with `makepkg --printsrcinfo`.
4. Pushes to the AUR first, then commits to this repo. If the AUR push fails, nothing is committed here, so the same update is retried on the next run.

If one package fails, the others still run, and the job finishes red at the end.

## Repository layout

```text
.
├── .github/workflows/update-aur.yml   # scheduled + manual workflow
├── scripts/update.sh                  # version check, bump, AUR sync
└── src/
    └── <package>/                     # one directory per AUR package
        ├── PKGBUILD
        ├── .SRCINFO
        ├── .nvchecker.toml            # how to find the upstream version
        └── ...                        # patches, .desktop files, icons, etc.
```

## Setup (for your own fork)

1. Push this repo to GitHub.
2. Go to **Settings → Secrets and variables → Actions → New repository secret** and add:
   - `AUR_SSH_PRIVATE_KEY`: the **passphrase-less** private key matching the public key on your AUR account, including the `-----BEGIN ... END-----` lines. A dedicated key for this purpose is recommended.
3. (Optional) In the **Variables** tab, set `AUR_GIT_NAME` and `AUR_GIT_EMAIL`, the author of the AUR commits. Defaults: `fr0stb1rd` / `fr0stb1rd@proton.me`.
4. Open **Actions → Update AUR packages → Run workflow** and try it with `dry_run` checked first. Nothing is pushed anywhere in a dry run.

The manual run also accepts a `package` input (a directory name under `src/`) to process a single package.

## Adding a package

Create `src/<name>/` containing the `PKGBUILD`, a `.nvchecker.toml`, and any other files the package needs. Everything else is automatic:

- a missing `.SRCINFO` is generated;
- the AUR repository name is taken from `pkgbase` in `.SRCINFO`, so the directory name may differ from the package name;
- if the package does not exist on the AUR yet, the first push creates it.

Example `.nvchecker.toml`:

```toml
[my-package-bin]
source = "github"
github = "owner/project"
use_latest_release = true
prefix = "v"
```

The script uses the section named like the directory if there is one, otherwise the first section in the file. See the [nvchecker documentation](https://nvchecker.readthedocs.io/en/latest/usage.html) for all available sources.

## Notes

- This repository is the single source of truth: manual changes made directly on the AUR are overwritten by the version here on the next run.
- Packages are not built or tested. Only version, checksums, and `.SRCINFO` are updated. If upstream changes its packaging (file names, directory layout), the `PKGBUILD` has to be fixed by hand.
- AUR files must be flat (no subdirectories) and each under 250 kB; the script refuses to push otherwise.
- GitHub may disable scheduled workflows in public repos after 60 days without activity. If that happens, re-enable the workflow in the Actions tab.

## Local testing

On Arch Linux, run a dry run for one or more packages (space-separated directory names):

```bash
DRY_RUN=1 ONLY="open-suite-bin-aur" bash scripts/update.sh
```

When running as a non-root user, add `AS_BUILDER=""`. Set `GITHUB_TOKEN` to avoid GitHub API rate limits in nvchecker.

## License

The scripts and metadata in this repository are released under the [MIT License](LICENSE).
Packaged software remains under its own upstream license.