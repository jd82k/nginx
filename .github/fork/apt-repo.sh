#!/bin/bash
# Make the signed apt repositories for GitHub Pages from one build's packages.
#
#   apt-repo.sh <packages dir> <site dir>
#
# <packages dir> holds one packages-<system>-<arch> directory per target, as the build job
# uploads them. Debian and Ubuntu each get a repository laid out like nginx.org's:
#
#   deb [signed-by=…] https://<owner>.github.io/nginx/debian trixie nginx
#
# Only the newest build is kept, without the -dbg packages (they are in the releases).
# The signing key is the only secret key in the default GnuPG home; its public half is
# copied to <site dir>/nginx-fork.asc.
set -euo pipefail
shopt -s nullglob

PACKAGES="$(realpath "${1:?packages directory}")"
mkdir -p "${2:?site directory}"
SITE="$(realpath "$2")"

for dir in "$PACKAGES"/packages-debian* "$PACKAGES"/packages-ubuntu*; do
  target="${dir##*/packages-}"
  distro="${target%%[0-9]*}"
  arch="${target##*-}"
  for deb in "$dir"/*.deb; do
    case "$deb" in *-dbg_*) continue ;; esac
    codename="${deb##*~}"
    codename="${codename%%_*}"
    mkdir -p "$SITE/$distro/pool/$codename/$arch"
    cp "$deb" "$SITE/$distro/pool/$codename/$arch/"
  done
done

for repo in "$SITE"/debian "$SITE"/ubuntu; do
  [ -d "$repo" ] || continue
  cd "$repo"
  for pool in pool/*; do
    codename="${pool#pool/}"
    archs=()
    for archpool in "$pool"/*; do
      arch="${archpool##*/}"
      archs+=("$arch")
      out="dists/$codename/nginx/binary-$arch"
      mkdir -p "$out"
      apt-ftparchive packages "$archpool" >"$out/Packages"
      gzip -9kn "$out/Packages"
    done
    apt-ftparchive \
      -o APT::FTPArchive::Release::Origin="$GITHUB_REPOSITORY_OWNER" \
      -o APT::FTPArchive::Release::Label="nginx with fixes" \
      -o APT::FTPArchive::Release::Suite="$codename" \
      -o APT::FTPArchive::Release::Codename="$codename" \
      -o APT::FTPArchive::Release::Architectures="${archs[*]}" \
      -o APT::FTPArchive::Release::Components=nginx \
      release "dists/$codename" >Release.new
    mv Release.new "dists/$codename/Release"
    gpg --batch --yes --clearsign -o "dists/$codename/InRelease" "dists/$codename/Release"
    gpg --batch --yes --armor --detach-sign -o "dists/$codename/Release.gpg" "dists/$codename/Release"
    echo "$repo $codename: ${archs[*]}"
  done
done

gpg --armor --export >"$SITE/nginx-fork.asc"
[ -s "$SITE/nginx-fork.asc" ] || { echo "No signing key in GnuPG" >&2; exit 1; }
