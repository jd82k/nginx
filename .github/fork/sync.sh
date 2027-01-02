#!/usr/bin/env bash
# Rebuilds this fork's "patched" branch: upstream nginx's development branch (master), plus the
# fixes listed in .github/fork/fixes, plus this fork's own files (.github/fork, its workflow and
# PATCHED.md). Also keeps the fork's master equal to upstream's.
#
# Run by .github/workflows/fork-sync.yml, from a checkout of "patched" with all history, pushing
# with a token that may change workflow files (upstream commits do). Needs UPSTREAM (owner/name)
# and GH_TOKEN for the GitHub API; writes changed, version, revision, apk_revision, failed (the
# number of fixes left out) and sha to $GITHUB_OUTPUT.
#
# A fix is a branch of this fork, made from upstream's master (or from the fix above it in the
# fixes file, when it does not apply without it), whose own commits are the fix. Those commits
# are copied onto upstream's master (cherry-pick). Once upstream has the fix (its pull request is
# merged, or the copy changes nothing), its line is taken out of the fixes file. A fix that no
# longer applies is left out and listed in PATCHED.md, and the workflow ends with an error after
# publishing, so that someone brings the branch up to date or takes it out.
#
# Packages are <version>-<revision>: the version in upstream's src/core/nginx.h (master carries
# the next release's number) and 0.patched<UTC date and time>.g<upstream commit>, e.g.
# 1.31.11-0.patched202612091717.ge76b6746, which sorts below nginx.org's 1.31.11-1. Alpine wants
# a number for its revision: minutes since 2026-01-01 UTC.
set -euo pipefail

: "${UPSTREAM:?owner/name of the upstream repository}"
OUT="${GITHUB_OUTPUT:-/dev/stdout}"
KEEP="$(mktemp -d)"
BRANCH=master

git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"

# This fork's own files, from the "patched" being rebuilt.
cp -r .github/fork "$KEEP/fork"
cp -r .github/workflows "$KEEP/workflows"

git remote add upstream "https://github.com/$UPSTREAM.git" 2>/dev/null || true
git fetch --quiet --no-tags upstream "$BRANCH"

# The fork's master: as upstream's. Only ever moves forward; one that went its own way stops the
# run.
git push --quiet origin "refs/remotes/upstream/$BRANCH:refs/heads/$BRANCH"

base="$(git rev-parse --short=8 "refs/remotes/upstream/$BRANCH")"
echo "Upstream's $BRANCH at $base"
git checkout --quiet --detach "refs/remotes/upstream/$BRANCH"

applied=""
included=""
failed=""
keptfixes=""
# All fix branches at once.
git fetch --quiet origin "+refs/heads/fix/*:refs/remotes/origin/fix/*" "+refs/heads/feat/*:refs/remotes/origin/feat/*"

# A branch built on one above it in fixes brings only its own commits.
earlier=()
while IFS=$'\t' read -r branch link title || [ -n "$branch" ]; do
  case "$branch" in "" | "#"*) keptfixes+="$branch${link:+$'\t'$link}${title:+$'\t'$title}"$'\n'; continue ;; esac
  line="- [$title]($link) (branch \`$branch\`)"
  case "$link" in
  "https://github.com/$UPSTREAM/pull/"*)
    if [ "$(gh api "repos/$UPSTREAM/pulls/${link##*/}" --jq .merged || echo unknown)" = true ]; then
      echo "$branch: merged upstream, taken out of the fixes"
      included+="$line"$'\n'
      earlier+=("^refs/remotes/origin/$branch")
      continue
    fi
    ;;
  esac
  git rev-parse --verify --quiet "refs/remotes/origin/$branch" >/dev/null ||
    git fetch --quiet origin "+refs/heads/$branch:refs/remotes/origin/$branch"
  commits="$(git rev-list --reverse --no-merges "refs/remotes/origin/$branch" "^refs/remotes/upstream/$BRANCH" "${earlier[@]}")"
  earlier+=("^refs/remotes/origin/$branch")
  before="$(git rev-parse HEAD)"
  # shellcheck disable=SC2086 # one commit id per word
  if [ -n "$commits" ] && ! git cherry-pick --empty=drop $commits; then
    git cherry-pick --abort || true
    git reset --quiet --hard "$before"
    echo "::warning::$branch does not apply to upstream's $BRANCH with the fixes above it, left out. Bring it up to date with upstream's $BRANCH, or take it out of .github/fork/fixes."
    failed+="$line"$'\n'
    keptfixes+="$branch"$'\t'"$link"$'\t'"$title"$'\n'
  elif [ "$(git rev-parse HEAD)" = "$before" ]; then
    echo "$branch: already in upstream's $BRANCH, taken out of the fixes"
    included+="$line"$'\n'
  else
    echo "$branch: applied"
    applied+="$line"$'\n'
    keptfixes+="$branch"$'\t'"$link"$'\t'"$title"$'\n'
  fi
done <"$KEEP/fork/fixes"

version="$(sed -n 's/^#define NGINX_VERSION *"\(.*\)"/\1/p' src/core/nginx.h)"
now="$(date -u +%s)"
revision="0.patched$(date -u -d "@$now" +%Y%m%d%H%M).g$base"
apk_revision="$(((now - $(date -u -d 2026-01-01 +%s)) / 60))"

# Only this fork's workflow: upstream's run upstream's checks with upstream's secrets.
rm -rf .github/workflows .github/fork
cp -r "$KEEP/workflows" .github/workflows
cp -r "$KEEP/fork" .github/fork
printf '%s' "$keptfixes" >.github/fork/fixes

owner="${GITHUB_REPOSITORY_OWNER:-jd82k}"
count="$(printf '%s' "$applied" | grep -c '^- ' || true)"
{
  echo "# nginx master, patched"
  echo
  echo "This branch is nginx's development branch \`$BRANCH\` at [$base](https://github.com/$UPSTREAM/commit/$base) (version $version, not yet released) with the $count fixes below: bug fixes waiting in nginx's pull requests, and a few of this fork's own for bugs reported in nginx's issues."
  echo "It is rebuilt every day from nginx's \`$BRANCH\`, so it is force-pushed; each fix also has a branch of its own."
  echo
  echo "## Packages"
  echo
  echo "Each build is a [release](https://github.com/$owner/nginx/releases) with packages for every system nginx.org builds for (Debian, Ubuntu, RHEL and derivatives, SLES, Alpine, Amazon Linux; x86_64 and arm64), made with nginx's own packaging ([nginx/pkg-oss](https://github.com/nginx/pkg-oss)): the same files, paths, user, configure arguments and modules as nginx.org's packages, which they replace."
  echo "Versions are \`$version-0.patched<date>.g<commit>\`, below nginx.org's \`$version-1\`: stop your package manager from replacing them (for example \`apt-mark hold nginx\`)."
  echo
  if [ -s "$KEEP/fork/apt-key.asc" ]; then
  pages="https://${owner,,}.github.io/nginx"
  cat <<EOF
On Debian and Ubuntu, a signed apt repository with the newest build (without the -dbg packages) keeps nginx up to date instead: first remove nginx.org's repository, whose versions are higher, then

\`\`\`
curl -fsSL $pages/nginx-fork.asc | gpg --dearmor -o /usr/share/keyrings/nginx-fork.gpg
. /etc/os-release
echo "deb [signed-by=/usr/share/keyrings/nginx-fork.gpg] $pages/\$ID \$VERSION_CODENAME nginx" >/etc/apt/sources.list.d/nginx-fork.list
apt update && apt install nginx
\`\`\`

The key's fingerprint is $(gpg --show-keys --with-colons "$KEEP/fork/apt-key.asc" | awk -F: '/^fpr/ { print $10; exit }').
EOF
  echo
  fi
  echo "Docker images, built the way [nginx/docker-nginx](https://github.com/nginx/docker-nginx) builds the official ones, from these packages: \`ghcr.io/$owner/nginx\`, tags \`latest\`, \`perl\`, \`otel\`, \`alpine\`, \`alpine-slim\`, \`alpine-perl\`, \`alpine-otel\`, each also with \`$version-\` in front."
  echo
  echo "## Fixes"
  echo
  if [ -n "$applied" ]; then printf '%s' "$applied"; else echo "None."; fi
  if [ -n "$failed" ]; then
    echo
    echo "## Fixes left out: they no longer apply"
    echo
    printf '%s' "$failed"
  fi
  if [ -n "$included" ]; then
    echo
    echo "## Fixes now upstream"
    echo
    printf '%s' "$included"
  fi
} >PATCHED.md

git add -A
git commit --quiet -m "Patched $BRANCH at $base: this fork's build and notes"

old="$(git rev-parse --verify --quiet refs/remotes/origin/patched || true)"
# PATCHED.md's text does not change from day to day unless the code does.
if [ -n "$old" ] && [ "$(git rev-parse 'HEAD^{tree}')" = "$(git rev-parse "$old^{tree}")" ]; then
  echo "Nothing changed."
  echo "changed=false" >>"$OUT"
  # Build what is on "patched", not this unpushed copy of it.
  git reset --quiet --hard "$old"
else
  git push --quiet --force-with-lease="refs/heads/patched:$old" origin "HEAD:refs/heads/patched"
  echo "changed=true" >>"$OUT"
fi
{
  echo "version=$version"
  echo "revision=$revision"
  echo "apk_revision=$apk_revision"
  echo "failed=$(printf '%s' "$failed" | grep -c '^- ' || true)"
  echo "sha=$(git rev-parse HEAD)"
} >>"$OUT"
