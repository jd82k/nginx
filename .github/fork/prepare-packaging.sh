#!/usr/bin/env bash
# Prepares nginx's packaging repository (nginx/pkg-oss) to build packages of this nginx tree
# instead of an nginx.org release: the way nginx.org builds its own packages, for every system
# it supports, with the same paths, user, configure arguments, systemd unit and modules.
#
# Run from the top of the nginx tree (a git checkout) with xsltproc, xmllint and perl. Arguments:
# the pkg-oss checkout to change in place and the package revision (the part after the "-"
# of a package version, e.g. 0.patched202612091717.ge76b6746).
#
# Makes the source tarball the way nginx's release makefile does (configure at the top, html and
# man pages, CHANGES), puts it where pkg-oss looks for nginx.org's tarball, with its checksum,
# and adds a changelog entry for this build to nginx and each module. Packages built from the
# result are <version in src/core/nginx.h>-<revision>; for Debian and Ubuntu with
# "~<codename>" after it, as nginx.org's.
set -euo pipefail

PKGOSS="$(realpath "${1:?pkg-oss checkout}")"
REVISION="${2:?package revision}"

version="$(sed -n 's/^#define NGINX_VERSION *"\(.*\)"/\1/p' src/core/nginx.h)"
[ -n "$version" ] || { echo "No NGINX_VERSION in src/core/nginx.h" >&2; exit 1; }

rm -rf tmp
make -f misc/GNUmakefile release >/dev/null
rm -rf tmp

sed -i "s/^NGINX_VERSION := .*/NGINX_VERSION := $version/" "$PKGOSS/contrib/src/nginx/version"
mkdir -p "$PKGOSS/contrib/tarballs"
mv "nginx-$version.tar.gz" "$PKGOSS/contrib/tarballs/"
# Once nginx.org has released this version, pkg-oss lists its tarball: replace that line.
sums="$PKGOSS/contrib/src/nginx/SHA512SUMS"
grep -v " nginx-$version.tar.gz\$" "$sums" >"$sums.new" || true
(cd "$PKGOSS/contrib/tarballs" && sha512sum "nginx-$version.tar.gz") >>"$sums.new"
mv "$sums.new" "$sums"

# A changelog entry on top of each package's changelog (docs/<package>.xml), a copy of its
# newest one with this build's version, date and text. pkg-oss puts the package's real version
# and revision in the newest entry.
for xml in "$PKGOSS"/docs/nginx.xml "$PKGOSS"/docs/nginx-module-*.xml; do
  VERSION="$version" REVISION="$REVISION" perl -0pi -e '
    my ($v, $r) = ($ENV{VERSION}, $ENV{REVISION});
    my @t = gmtime;
    my $date = sprintf "%04d-%02d-%02d", $t[5] + 1900, $t[4] + 1, $t[3];
    my $time = sprintf "%02d:%02d:%02d +0000", $t[2], $t[1], $t[0];
    s{(<changes\b.*?</changes>\s*)}{
      my $old = $1;
      my $new = $old;
      $new =~ s{\bver="[^"]*"}{ver="$v"} if $new =~ /apply="nginx"/;
      $new =~ s{\brev="[^"]*"}{rev="$r"};
      $new =~ s{\bbasever="[^"]*"}{basever="$v"};
      $new =~ s{\bdate="[^"]*"}{date="$date"};
      $new =~ s{\btime="[^"]*"}{time="$time"};
      $new =~ s{<change>.*</change>}{<change>\n<para>\nnginx $v-$r with the fixes listed in PATCHED.md\nat https://github.com/jd82k/nginx.\n</para>\n</change>}s;
      $new . $old
    }se;
  ' "$xml"
done

echo "Prepared $PKGOSS for nginx $version-$REVISION"
