#!/usr/bin/env bash
# Pousse puis pin un ou plusieurs paquets du flake sur Cachix en ne gardant
# qu'une seule révision par paquet (--keep-revisions 1) : à chaque nouvelle
# version, l'ancienne perd sa protection et devient éligible à la GC.
#
# Usage : pin-cachix.sh <attr> [<attr> ...]
#   <attr> = nom du paquet dans le flake (ex: faugus, scx.full)
#   Le nom du pin est l'attr avec les "." remplacés par "-" (scx.full -> scx-full).
#
# Pourquoi un push explicite : cachix-action ne pousse qu'à la fin du job, or
# `cachix pin` exige que le chemin soit déjà sur le cache.
set -euo pipefail

CACHE="${CACHIX_CACHE:-roudix}"

for attr in "$@"; do
  # Le build est quasi instantané ici : il est déjà dans le store local.
  out=$(nix build ".#${attr}" --no-link --print-out-paths | head -n1)
  cachix push "$CACHE" "$out"
  cachix pin "$CACHE" "${attr//./-}" "$out" --keep-revisions 1
  echo "Pinned ${attr} -> ${out}"
done
