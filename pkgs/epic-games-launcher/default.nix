# Epic Games Launcher (EGLv2) pour Linux — AppImage officiel.
#
# Même approche que nixus (appimageTools.wrapType2 + python3 + gnutls) : le
# lanceur télécharge lui-même GE-Proton, dont le point d'entrée est un script
# python3, et le TLS de Wine (schannel) charge le libgnutls de l'hôte.
#
# version / url / hash vivent dans source.json, mis à jour par update.sh
# (workflow update-epic-games-launcher.yml). Le lien public d'Epic redirige vers
# une URL versionnée .../Builds/EGLv2/<version>/Linux/...AppImage : on épingle
# cette URL, pas le lien public.
#
# Le lanceur force la mise à jour via un feature flag distant : si la version
# empaquetée n'est pas la dernière il bloque l'UI avec un popup. Le store est en
# lecture seule, donc l'auto-update interne est coupé et c'est le bump de
# source.json qui fait office de mise à jour.

{
  lib,
  appimageTools,
  fetchurl,
  python3,
  gnutls,
}:

let
  source = lib.importJSON ./source.json;

  # Le build id est encodé dans l'URL ("0.125.0%2Bg…") ; `version` est décodé
  # car `%` n'est pas valide dans un nom de store path.
  inherit (source) version;

  src = fetchurl { inherit (source) url hash; };

  appimageContents = appimageTools.extract {
    pname = "epic-games-launcher-contents";
    inherit version src;
  };
in

appimageTools.wrapType2 {
  pname = "epic-games-launcher";
  inherit version src;

  extraPkgs = pkgs: [
    python3
    gnutls
  ];

  profile = ''
    export EGL_DISABLE_SELF_UPDATE=1
  '';

  extraInstallCommands = ''
    install -m 444 -D ${appimageContents}/epic-games-launcher.desktop \
      $out/share/applications/epic-games-launcher.desktop
    substituteInPlace $out/share/applications/epic-games-launcher.desktop \
      --replace-fail 'Exec=EpicGamesLauncher' 'Exec=epic-games-launcher'
    cp -r ${appimageContents}/usr/share/icons $out/share/icons
  '';

  meta = {
    description = "Epic Games Launcher (build Linux natif, Preview ; lance les jeux Windows via son propre Proton)";
    homepage = "https://store.epicgames.com";
    license = lib.licenses.unfree;
    mainProgram = "epic-games-launcher";
    platforms = [ "x86_64-linux" ];
  };
}
