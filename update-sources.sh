#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

SOURCES=sources.json
OWNER=mos9527
REPO=SonyHeadphonesClient
BRANCH=${BRANCH:-v1-compat}

log() { echo "==> $*" >&2; }

api() {
  local auth=()
  [[ -n "${GITHUB_TOKEN:-}" ]] && auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
  curl -fsSL "${auth[@]}" -H "Accept: application/vnd.github+json" "$1"
}

prefetch() {
  nix --extra-experimental-features "nix-command flakes" store prefetch-file \
    --unpack --json "https://github.com/$1/$2/archive/$3.tar.gz" | jq -r .hash
}

cmake_tags() {
  tr -d '\r' | awk -v name="$1" '
    /FetchContent_Declare[ \t]*\(/ {
      decl = 1; cur = ""
      rest = $0; sub(/.*FetchContent_Declare[ \t]*\(/, "", rest)
      split(rest, w, /[ \t]+/)
      for (i in w) if (w[i] != "") { cur = w[i]; break }
      next
    }
    decl && cur == "" { if ($1 != "") cur = $1; next }
    decl && $1 == "GIT_TAG" && tolower(cur) == tolower(name) { print $2 }
    decl && /^[ \t]*\)/ { decl = 0 }
  '
}

get() { jq -r "$1 // empty" "$SOURCES"; }

set_entry() {
  local tmp
  tmp=$(mktemp)
  jq --arg k "$1" --arg o "$2" --arg r "$3" --arg ref "$4" --arg h "$5" \
    '.[$k] = ((.[$k] // {}) + {owner: $o, repo: $r, ref: $ref, hash: $h})' \
    "$SOURCES" >"$tmp"
  mv "$tmp" "$SOURCES"
}

[[ -f "$SOURCES" ]] || echo '{}' >"$SOURCES"
before=$(cat "$SOURCES")

log "Looking up $OWNER/$REPO@$BRANCH"
rev=$(git ls-remote "https://github.com/$OWNER/$REPO.git" "refs/heads/$BRANCH" | cut -f1)
[[ -n "$rev" ]] || { echo "could not resolve $BRANCH" >&2; exit 1; }

old_rev=$(get .client.ref)
old_hash=$(get .client.hash)
if [[ "$rev" != "$old_rev" || -z "$old_hash" ]]; then
  log "client: ${old_rev:-none} -> $rev"
  hash=$(prefetch "$OWNER" "$REPO" "$rev")
  set_entry client "$OWNER" "$REPO" "$rev" "$hash"
  date=$(api "https://api.github.com/repos/$OWNER/$REPO/commits/$rev" \
    | jq -r '.commit.committer.date[:10]')
  tmp=$(mktemp)
  jq --arg v "unstable-$date" '.client.version = $v' "$SOURCES" >"$tmp" && mv "$tmp" "$SOURCES"
else
  log "client: up to date ($rev)"
fi

log "Reading dependency pins from contrib/CMakeLists.txt@$rev"
cmake_file=$(curl -fsSL \
  "https://raw.githubusercontent.com/$OWNER/$REPO/$rev/contrib/CMakeLists.txt")

sync_dep() {
  local key=$1 name=$2 owner=$3 repo=$4 ref old_ref old_hash hash
  ref=$(cmake_tags "$name" <<<"$cmake_file" | grep -vE '^[0-9a-f]{40}$' | tail -n1 || true)
  if [[ -z "$ref" ]]; then
    ref=$(cmake_tags "$name" <<<"$cmake_file" | tail -n1 || true)
  fi
  if [[ -z "$ref" ]]; then
    echo "::warning::no GIT_TAG found for $name in contrib/CMakeLists.txt" >&2
    return
  fi
  old_ref=$(get ".$key.ref")
  old_hash=$(get ".$key.hash")
  if [[ "$ref" != "$old_ref" || -z "$old_hash" ]]; then
    log "$key: ${old_ref:-none} -> $ref"
    hash=$(prefetch "$owner" "$repo" "$ref")
    set_entry "$key" "$owner" "$repo" "$ref" "$hash"
  else
    log "$key: up to date ($ref)"
  fi
}

sync_dep fmt   fmt   fmtlib       fmt
sync_dep sdl3  SDL3  libsdl-org   SDL
sync_dep imgui imgui ocornut      imgui

if [[ "${CHECK_LATEST:-1}" == 1 ]]; then
  for key in fmt sdl3 imgui; do
    o=$(get ".$key.owner"); r=$(get ".$key.repo"); pinned=$(get ".$key.ref")
    latest=$(api "https://api.github.com/repos/$o/$r/releases/latest" 2>/dev/null \
      | jq -r '.tag_name // empty' || true)
    if [[ -n "$latest" && "$latest" != "$pinned" ]]; then
      echo "::notice::$key: project pins $pinned, newest release is $latest (not applied)" >&2
    fi
  done
fi

jq -S . "$SOURCES" >"$SOURCES.tmp" && mv "$SOURCES.tmp" "$SOURCES"

if [[ "$before" != "$(cat "$SOURCES")" ]]; then
  log "sources.json changed"
  [[ -n "${GITHUB_OUTPUT:-}" ]] && echo "changed=true" >>"$GITHUB_OUTPUT"
else
  log "no changes"
  [[ -n "${GITHUB_OUTPUT:-}" ]] && echo "changed=false" >>"$GITHUB_OUTPUT"
fi
exit 0
