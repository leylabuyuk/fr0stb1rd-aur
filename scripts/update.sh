#!/usr/bin/env bash
# For every AUR package under src/:
#   1. Ask nvchecker for the latest upstream version
#   2. If it is newer than pkgver in the PKGBUILD: bump pkgver, reset pkgrel=1,
#      refresh the checksums
#   3. Regenerate .SRCINFO
#   4. Push to AUR if anything changed
#   5. Commit to this repo if anything changed (the workflow does the git push)
#
# Environment variables (all optional):
#   DRY_RUN=1        do not commit or push anything, only show what would happen
#   ONLY="a b"       only process these src/ directories
#   GITHUB_TOKEN     avoids GitHub API rate limits in nvchecker
#   AUR_GIT_NAME / AUR_GIT_EMAIL   author of the AUR commits
#   AUR_BASE         default: ssh://aur@aur.archlinux.org
#   AS_BUILDER       command prefix used to run makepkg/updpkgsums
#                    (makepkg refuses to run as root; default: "runuser -u builder --")

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKG_ROOT="${PKG_ROOT:-$ROOT/src}"
AUR_BASE="${AUR_BASE:-ssh://aur@aur.archlinux.org}"
AUR_GIT_NAME="${AUR_GIT_NAME:-fr0stb1rd}"
AUR_GIT_EMAIL="${AUR_GIT_EMAIL:-fr0stb1rd@proton.me}"
DRY_RUN="${DRY_RUN:-0}"
ONLY="${ONLY:-}"
read -r -a BUILDER <<< "${AS_BUILDER-runuser -u builder --}"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export SRCDEST="$WORK/srcdest" BUILDDIR="$WORK/build" PKGDEST="$WORK/pkgdest"
mkdir -p "$SRCDEST" "$BUILDDIR" "$PKGDEST" "$WORK/aur"
chmod 777 "$SRCDEST" "$BUILDDIR" "$PKGDEST"   # the builder user must be able to write here
chmod 711 "$WORK"                                # ...and to traverse mktemp's private 0700 directory

KEYFILE="$WORK/keyfile.toml"
{
  echo "[keys]"
  [[ -n "${GITHUB_TOKEN:-}" ]] && printf 'github = "%s"\n' "$GITHUB_TOKEN"
} > "$KEYFILE"
chmod 600 "$KEYFILE"

log()  { printf '    %s\n' "$*"; }
warn() { printf '::warning::%s\n' "$*"; }

as_builder() {
  "${BUILDER[@]}" env SRCDEST="$SRCDEST" BUILDDIR="$BUILDDIR" PKGDEST="$PKGDEST" "$@"
}

# Read a plain key=value line from a PKGBUILD without sourcing it.
get_assign() { sed -n "s/^$2=//p" "$1" | head -n1 | tr -d "'\""; }

# Ask nvchecker for the upstream version. Uses the section named like the
# package directory if there is one, otherwise the first version found.
latest_version() {
  local dir="$1" name="$2" tmp="$WORK/nv.out"
  (cd "$dir" && nvchecker -c .nvchecker.toml -k "$KEYFILE" --logger json) >"$tmp" 2>&1
  python3 - "$name" "$tmp" <<'PY'
import json, sys
name, path = sys.argv[1], sys.argv[2]
found = []
for line in open(path, encoding="utf-8", errors="replace"):
    try:
        d = json.loads(line)
    except ValueError:
        continue
    if isinstance(d, dict) and d.get("name") and d.get("version"):
        found.append((d["name"], d["version"]))
if not found:
    sys.stderr.write(open(path, encoding="utf-8", errors="replace").read())
    sys.exit(1)
print(next((v for n, v in found if n == name), found[0][1]))
PY
}

version_gt() {  # $1 > $2 ?
  if command -v vercmp >/dev/null 2>&1; then
    [[ "$(vercmp "$1" "$2")" -gt 0 ]]
  else
    [[ "$1" != "$2" && "$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -n1)" == "$1" ]]
  fi
}

# Mirror the package directory (files git tracks or would track, i.e. not
# ignored) into the AUR repo; commit and push if there is a difference.
sync_aur() {
  local dir="$1" pkgbase="$2" msg="$3" clone="$WORK/aur/$2"

  git clone -q "$AUR_BASE/$pkgbase.git" "$clone" || { warn "$pkgbase: could not clone the AUR repository"; return 1; }
  git -C "$clone" checkout -q -B master

  find "$clone" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
  (cd "$dir" && git ls-files -z --cached --others --exclude-standard | xargs -0 -r cp --parents -t "$clone")
  # AUR files are plain 644; the repo may track some with the executable bit
  # (e.g. committed from Windows/WSL), which would show up as mode-only diffs.
  find "$clone" -path "$clone/.git" -prune -o -type f -exec chmod 644 {} +

  # AUR rules: no subdirectories, no file larger than 250 kB (otherwise the
  # push is rejected by the AUR git hook with an obscure message).
  if [[ -n "$(find "$clone" -mindepth 1 -maxdepth 1 -type d ! -name .git -print -quit)" ]]; then
    warn "$pkgbase: package directory contains a subdirectory, AUR does not allow that"
    return 1
  fi
  if [[ -n "$(find "$clone" -path "$clone/.git" -prune -o -type f -size +250000c -print -quit)" ]]; then
    warn "$pkgbase: a file is larger than 250 kB, AUR does not allow that"
    return 1
  fi

  git -C "$clone" add -A
  if git -C "$clone" diff --cached --quiet; then
    log "AUR: already up to date"
    return 0
  fi

  if [[ "$DRY_RUN" == "1" ]]; then
    log "AUR (dry-run): these changes would be pushed:"
    git -C "$clone" diff --cached --stat | sed 's/^/        /'
    return 0
  fi

  git -C "$clone" -c user.name="$AUR_GIT_NAME" -c user.email="$AUR_GIT_EMAIL" commit -q -m "$msg" || return 1
  git -C "$clone" push -q origin master || { warn "$pkgbase: AUR push failed"; return 1; }
  log "AUR: pushed ($msg)"
}

process_pkg() {
  local dir="$1" name msg cur new pkgbase
  name="$(basename "$dir")"
  msg="sync"

  [[ -f "$dir/PKGBUILD" ]] || { log "no PKGBUILD, skipped"; return 0; }
  cur="$(get_assign "$dir/PKGBUILD" pkgver)"

  if [[ -f "$dir/.nvchecker.toml" ]]; then
    new="$(latest_version "$dir" "$name")" || { warn "$name: nvchecker could not get the version"; return 1; }
    log "current: $cur  upstream: $new"

    if [[ "$new" != "$cur" ]]; then
      if version_gt "$new" "$cur"; then
        log "new version: $cur -> $new"
        sed -i -e "s/^pkgver=.*/pkgver=$new/" -e 's/^pkgrel=.*/pkgrel=1/' "$dir/PKGBUILD"
        if ! (cd "$dir" && as_builder updpkgsums); then
          warn "$name: updpkgsums failed, reverting changes"
          git -C "$ROOT" checkout -q -- "$dir"
          return 1
        fi
        msg="upgpkg: $new-1"
      else
        warn "$name: upstream ($new) looks older than the current version ($cur), left untouched"
      fi
    fi
  else
    log "no .nvchecker.toml, version check skipped"
  fi

  # Always keep .SRCINFO consistent with the PKGBUILD
  if ! (cd "$dir" && as_builder makepkg --printsrcinfo > .SRCINFO.new); then
    warn "$name: could not generate .SRCINFO"; rm -f "$dir/.SRCINFO.new"
    git -C "$ROOT" checkout -q -- "$dir"
    return 1
  fi
  # Overwrite in place so the file mode tracked by git is kept (mv would
  # replace it with the builder's 644 and show a mode-only change).
  if [[ -f "$dir/.SRCINFO" ]]; then
    cat "$dir/.SRCINFO.new" > "$dir/.SRCINFO" && rm -f "$dir/.SRCINFO.new"
  else
    mv "$dir/.SRCINFO.new" "$dir/.SRCINFO"
  fi

  pkgbase="$(sed -n 's/^pkgbase = //p' "$dir/.SRCINFO" | head -n1)"
  [[ -n "$pkgbase" ]] || { warn "$name: no pkgbase in .SRCINFO"; return 1; }

  # AUR first, then GitHub: if the AUR push fails, nothing is committed here,
  # so the same update is retried on the next run.
  sync_aur "$dir" "$pkgbase" "$msg" || return 1

  if [[ "$DRY_RUN" == "1" ]]; then
    log "GitHub (dry-run): these files would be committed:"
    git -C "$ROOT" status --short -- "$dir" | sed 's/^/        /'
    git -C "$ROOT" checkout -q -- "$dir"   # keep the working tree clean after a dry run
    return 0
  fi

  git -C "$ROOT" add -A -- "$dir"
  if ! git -C "$ROOT" diff --cached --quiet -- "$dir"; then
    git -C "$ROOT" commit -q -m "$name: $msg" -- "$dir"
    log "GitHub: committed"
  fi
}

failed=()
updated=0
for dir in "$PKG_ROOT"/*/; do
  dir="${dir%/}"
  name="$(basename "$dir")"
  if [[ -n "$ONLY" && " $ONLY " != *" $name "* ]]; then continue; fi
  echo "==> $name"
  before="$(git -C "$ROOT" rev-parse HEAD)"
  if ! process_pkg "$dir"; then failed+=("$name"); fi
  [[ "$(git -C "$ROOT" rev-parse HEAD)" != "$before" ]] && updated=$((updated + 1))
done

echo
echo "Packages updated: $updated"
if ((${#failed[@]})); then
  echo "Failed: ${failed[*]}"
  exit 1
fi
