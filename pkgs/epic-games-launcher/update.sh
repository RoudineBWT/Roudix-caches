#!/usr/bin/env bash
# Met à jour pkgs/epic-games-launcher/source.json depuis l'AppImage officiel.
#
# Le lien public redirige vers l'URL versionnée du dernier build :
#   .../Builds/EGLv2/<version>/Linux/EpicGamesLauncher-x86_64.AppImage
# (<version> arrive encodé : 0.125.0%2Bg9b596b0). On épingle cette URL.
#
# Usage : ./pkgs/epic-games-launcher/update.sh
# Sur GitHub Actions, écrit changed/version/previous dans $GITHUB_OUTPUT.
set -euo pipefail

cd "$(dirname "$0")"

LATEST_LINK="https://launcher-public-service-prod06.ol.epicgames.com/launcher/api/installer/download/EpicGamesLauncher-x86_64.AppImage"

url=$(curl -fsSIL -o /dev/null -w '%{url_effective}' "$LATEST_LINK")

# Epic peut ajouter une query string (?launcherfilename=...) ou un fragment à
# l'URL finale : on les retire avant de valider et d'épingler l'URL.
url=${url%%[?#]*}

case "$url" in
  https://*"/Builds/EGLv2/"*"/Linux/EpicGamesLauncher-x86_64.AppImage") ;;
  *)
    echo "::error::URL inattendue après redirection : $url" >&2
    exit 1
    ;;
esac

version=${url#*/Builds/EGLv2/}
version=${version%%/Linux/*}
version=${version//%2B/+}

current=$(jq -r .version source.json)

emit() {
  if [ -n "${GITHUB_OUTPUT:-}" ]; then echo "$1" >> "$GITHUB_OUTPUT"; fi
}

emit "version=$version"
emit "previous=$current"

if [ "$version" = "$current" ]; then
  echo "Déjà à jour ($version)."
  emit "changed=false"
  exit 0
fi

echo "Mise à jour : $current → $version"

raw=$(nix-prefetch-url --type sha256 "$url" 2>/dev/null | tail -1)
hash=$(nix hash convert --hash-algo sha256 --to sri "$raw")

jq -n --arg version "$version" --arg url "$url" --arg hash "$hash" \
  '{version: $version, url: $url, hash: $hash}' > source.json

emit "changed=true"
echo "source.json mis à jour."
