#!/usr/bin/env bash
# Push then pin one or more flake packages on Cachix, keeping only one
# revision per package (--keep-revisions 1): on each new version, the old
# one loses its protection and becomes eligible for GC.
#
# Usage: pin-cachix.sh <attr> [<attr> ...]
#   <attr> = package name in the flake (e.g. faugus, scx.full)
#   The pin name is the attr with "." replaced by "-" (scx.full -> scx-full).
#
# Why an explicit push: cachix-action only pushes at the end of the job, but
# `cachix pin` requires the path to already be on the cache.
set -euo pipefail

CACHE="${CACHIX_CACHE:-roudix}"

for attr in "$@"; do
  # This build is near instant: the output is already in the local store.
  out=$(nix build ".#${attr}" --no-link --print-out-paths | head -n1)
  cachix push "$CACHE" "$out"
  if log=$(cachix pin "$CACHE" "${attr//./-}" "$out" --keep-revisions 1 2>&1); then
    printf '%s\n' "$log"
    echo "Pinned ${attr} -> ${out}"
  elif grep -q "is not in this cache or its configured Cachix upstreams" <<<"$log" &&
    nix path-info --store https://cache.nixos.org "$out" >/dev/null 2>&1; then
    # cachix push skips what is already on cache.nixos.org, and the pin is then
    # rejected. The path is still available there: nothing to protect here.
    echo "::notice::${attr} not pinned: ${out} is served by cache.nixos.org"
  else
    printf '%s\n' "$log" >&2
    exit 1
  fi
done
