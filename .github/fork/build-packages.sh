#!/usr/bin/env bash
# Builds and tests nginx and its modules as nginx.org packages them, for the system this runs on:
# Debian and Ubuntu (.deb), RHEL and derivatives, Amazon Linux and SLES (.rpm), or Alpine
# (.apk). Run as root in a container of that system, with bash, from anywhere. Arguments: the
# pkg-oss checkout prepare-packaging.sh made (changed in place), the package revision given to
# it, and the directory for the packages.
#
# The same steps as pkg-oss's own CI (.github/workflows/ci.yml there): install the tools,
# generate each package's build files, install its build dependencies, build it; then run
# nginx's test suite (nginx-tests) and the modules' tests against the built binary with every
# module loaded.
set -euo pipefail

PKGOSS="$(realpath "${1:?prepared pkg-oss checkout}")"
REVISION="${2:?package revision}"
mkdir -p "${3:?output directory}"
OUT="$(realpath "$3")"

MODULES=(acme geoip image-filter njs otel perl xslt)
TARGETS=(base "${MODULES[@]/#/module-}")
# The revision of every package, over pkg-oss's "1".
VARS=("BASE_RELEASE=$REVISION")
for m in "${MODULES[@]}"; do VARS+=("MODULE_RELEASE_${m//-/_}=$REVISION"); done
# Tests run as root here.
export TEST_NGINX_GLOBALS="user root;"

# nginx's test suite and the modules' tests, as "make test" stages them, without the one test
# that sets "user" itself and so fails to start with TEST_NGINX_GLOBALS above.
run_tests() {
  make "${VARS[@]}" nginx-tests pkg-oss-tests
  rm -f nginx-tests/proxy_bind_transparent.t
  # The acme tests use the pebble that nginx-acme pins (downloaded and checked by its script),
  # as pkg-oss's CI does, not one the system may have.
  local pebble
  pebble="$(find "$PKGOSS" -path '*/nginx-acme-*/build/get-pebble.pl' -type f | head -1)"
  [ -n "$pebble" ] || { echo "nginx-acme's get-pebble.pl not found" >&2; exit 1; }
  TEST_NGINX_PEBBLE_BINARY="$(perl "$pebble")"
  export TEST_NGINX_PEBBLE_BINARY
  make "${VARS[@]}" test
}

. /etc/os-release
mkdir -p "$OUT"

# nginx-acme is Rust; pkg-oss's CI uses this toolchain.
install_rust() {
  curl -fsSL https://sh.rustup.rs | sh -s -- -y --profile minimal --default-toolchain 1.86.0
  export PATH="$HOME/.cargo/bin:$PATH"
}

case "$ID" in
debian | ubuntu)
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  apt-get install -qq -y --no-install-recommends \
    ca-certificates curl devscripts equivs git libxml2-utils lsb-release make xsltproc \
    libio-socket-ssl-perl libio-socket-inet6-perl libgssapi-perl libkrb5-dev \
    krb5-kdc krb5-admin-server krb5-user >/dev/null
  install_rust
  cd "$PKGOSS/debian"
  version="$(make --eval 'nv:; @echo $(BASE_VERSION)' nv)"
  for t in "${TARGETS[@]}"; do
    make "${VARS[@]}" "rules-$t"
    # Retried once with a fresh index: a mirror can drop a package superseded since the update.
    for try in 1 2; do
      mk-build-deps --install --remove \
        --tool="apt-get -o Debug::pkgProblemResolver=yes --no-install-recommends --yes" \
        "debuild-$t/nginx-$version/debian/control" && break
      [ "$try" = 2 ] && exit 1
      apt-get update -qq
    done
  done
  make "${VARS[@]}" "${TARGETS[@]}"
  run_tests
  find "$PKGOSS/.." -maxdepth 1 -type f \( -name '*.deb' -o -name '*.ddeb' \) -exec cp {} "$OUT/" \;
  ;;

almalinux | rocky | rhel | centos | amzn | opensuse-leap | sles)
  if [ "$ID" = opensuse-leap ] || [ "$ID" = sles ]; then
    # Leap 15.6 is past its end of life: the image has newer packages than its frozen
    # repositories, which then cannot install some -devel packages. Align it first.
    zypper -n -q dup -y --allow-downgrade
    zypper -n -q install -y curl gcc gcc-c++ git libxslt-tools libxml2-tools make rpm-build \
      which xz tar gzip openssl perl perl-IO-Socket-SSL perl-JSON krb5-server krb5-client krb5-devel
    for p in perl-IO-Socket-INET6 perl-GSSAPI; do zypper -n -q install -y "$p" || true; done
    builddep() { zypper -n -q install -y $(rpmspec -q --buildrequires "$1" | sed 's/ .*//'); }
    # nginx.org's SLES packages are .sles15 and .sles16; openSUSE sets no dist tag.
    echo "%dist .sles${VERSION_ID%%.*}" >>"$HOME/.rpmmacros"
  else
    dnf -q -y install 'dnf-command(config-manager)' 'dnf-command(builddep)'
    if [ "$ID" != amzn ]; then
      dnf -q -y install epel-release
      case "$VERSION_ID" in 8*) dnf config-manager --set-enabled powertools ;; *) dnf config-manager --set-enabled crb ;; esac
    fi
    dnf -q -y install --allowerasing curl gcc gcc-c++ git libxslt make openssl rpm-build which xz tar \
      perl perl-Digest-MD5 perl-Digest-SHA perl-ExtUtils-Embed perl-IO-Compress perl-IO-Socket-SSL \
      perl-JSON-PP perl-Test-Simple krb5-server krb5-workstation krb5-devel
    # Not packaged everywhere (FindBin is part of perl on el8); tests needing them skip.
    for p in perl-FindBin perl-IO-Socket-INET6 perl-GSSAPI; do dnf -q -y install "$p" || true; done
    builddep() { dnf -q -y builddep "$1"; }
  fi
  install_rust
  cd "$PKGOSS/rpm/SPECS"
  make "${VARS[@]}" nginx.spec
  builddep nginx.spec
  for m in "${MODULES[@]}"; do
    make "${VARS[@]}" "nginx-module-$m.spec"
    builddep "nginx-module-$m.spec"
  done
  make "${VARS[@]}" "${TARGETS[@]}"
  run_tests
  find "$PKGOSS/rpm/RPMS" -type f -name '*.rpm' -exec cp {} "$OUT/" \;
  ;;

alpine)
  apk add -q abuild bash build-base coreutils curl findutils git make xz perl \
    perl-io-socket-ssl perl-io-socket-inet6 perl-utils perl-cryptx perl-dev perl-fcgi \
    perl-parse-recdescent perl-protocol-websocket krb5-server krb5 krb5-dev perl-gssapi
  # abuild refuses to run as root without -F.
  printf '#!/bin/sh\nSETFATTR=true /usr/bin/abuild -F "$@"\n' >/usr/local/bin/abuild
  chmod +x /usr/local/bin/abuild
  install_rust
  cd "$PKGOSS/alpine"
  for t in "${TARGETS[@]}"; do
    make "${VARS[@]}" "abuild-$t"
    # APKBUILDs use unset variables (srcdir), so read them without set -u.
    deps="$(set +u; . "./abuild-$t/APKBUILD"; echo "$makedepends")"
    [ -n "$deps" ] || { echo "No makedepends in abuild-$t" >&2; exit 1; }
    apk add -q $deps
  done
  make "${VARS[@]}" "${TARGETS[@]}"
  run_tests
  find "$HOME/packages" -type f -name '*.apk' -exec cp {} "$OUT/" \;
  ;;

*)
  echo "Unsupported system: $ID" >&2
  exit 1
  ;;
esac

ls -l "$OUT"
