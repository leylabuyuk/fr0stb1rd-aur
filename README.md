# AUR packages – automatic updates

Every day (03:17 UTC) GitHub Actions checks every package under `src/`:

1. Finds the latest upstream version using `.nvchecker.toml`
2. If it is **newer** than `pkgver` in the PKGBUILD: bumps `pkgver`, resets `pkgrel=1`, refreshes the checksums with `updpkgsums`
3. Regenerates `.SRCINFO` with `makepkg --printsrcinfo`
4. Pushes to AUR, then commits to this repo

If one package fails, the others still run; the job finishes red at the end.

## Setup

1. Push this repo to GitHub.
2. **Settings → Secrets and variables → Actions → New repository secret**
   - `AUR_SSH_PRIVATE_KEY`: the **passphrase-less** private key matching the public key on your AUR account (the whole thing, including the `-----BEGIN ... END-----` lines).
3. (Optional) In the **Variables** tab, set `AUR_GIT_NAME` and `AUR_GIT_EMAIL`, the author of the AUR commits. Defaults: `fr0stb1rd` / `fr0stb1rd@proton.me`.
4. Go to **Actions → Update AUR packages → Run workflow** and try it with `dry_run` checked first.

## Adding a package

Create `src/<pkgname>/` and put the `PKGBUILD`, a `.nvchecker.toml` (section name = directory name) and any other files in it. Everything else is automatic. A missing `.SRCINFO` is generated, and if the package does not exist on AUR yet, the first push creates it.

## Notes

- GitHub may disable scheduled workflows in public repos after 60 days without activity; if that happens, re-enable it in the Actions tab.
- GitHub is the single source of truth: manual changes made directly on AUR are overwritten by the version in this repo on the next run.
- Packages are not built or tested; only version, checksums and `.SRCINFO` are updated. If upstream changes its packaging (file names, directory layout), you have to fix the PKGBUILD by hand.
- Local test: `DRY_RUN=1 ONLY=open-suite-bin bash scripts/update.sh` (on Arch; as a non-root user pass `AS_BUILDER=""`).
