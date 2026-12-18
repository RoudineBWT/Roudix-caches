{
  lib,
  fetchFromGitHub,
  # build
  coreutils,
  gettext,
  glib-networking,
  gobject-introspection,
  gtk4,
  hicolor-icon-theme,
  icoextract,
  libadwaita,
  libmanette,
  makeWrapper,
  meson,
  ninja,
  pkg-config,
  python3Packages,
  webkitgtk_6_0,
  wrapGAppsHook4,
  xdg-utils,
  # runtime
  umu-launcher,
  # Epic / GOG : faugus télécharge normalement ces binaires dans ~/.local/share,
  # mais les binaires PyInstaller de Heroic ne tournent pas sur NixOS (loader).
  # On utilise donc ceux de nixpkgs (ce sont ceux que heroic embarque aussi).
  legendary-gl,
  gogdl,
  # optionnel : lsfg-vk pour le frame generation (Lossless Scaling)
  # mettre à null si tu ne l'as pas dans ton flake
  lsfg-vk ? null,
}:

let
  pythonDeps = with python3Packages; [
    dbus-python
    pillow
    psutil
    pygobject3
    requests
    vdf
  ];

  pythonPath = python3Packages.makePythonPath pythonDeps;

  # Depuis la 2.1.0 les paths lsfg-vk ont migré dans path_manager.py. On
  # remplace les paths hardcodés par ceux du store Nix. Si lsfg-vk est null,
  # on laisse les paths upstream (détection runtime).
  lsfgSubstitutions = lib.optionalString (lsfg-vk != null) ''
    substituteInPlace faugus/path_manager.py \
      --replace-fail "/usr/lib/extensions/vulkan/lsfgvk/lib/liblsfg-vk.so" "${lsfg-vk}/lib/liblsfg-vk.so" \
      --replace-fail "/usr/lib/liblsfg-vk.so" "${lsfg-vk}/lib/liblsfg-vk.so" \
      --replace-fail "/usr/local/lib/liblsfg-vk.so" "${lsfg-vk}/lib/liblsfg-vk.so" \
      --replace-fail "/usr/lib64/liblsfg-vk.so" "${lsfg-vk}/lib/liblsfg-vk.so" \
      --replace-fail "/usr/lib/extensions/vulkan/lsfgvk/lib/liblsfg-vk-layer.so" "${lsfg-vk}/lib/liblsfg-vk-layer.so" \
      --replace-fail "/usr/lib/liblsfg-vk-layer.so" "${lsfg-vk}/lib/liblsfg-vk-layer.so" \
      --replace-fail "/usr/lib64/liblsfg-vk-layer.so" "${lsfg-vk}/lib/liblsfg-vk-layer.so"
  '';

in

python3Packages.buildPythonApplication rec {
  pname = "faugus-launcher";
  version = "2.6.5";

  src = fetchFromGitHub {
    owner = "Faugus";
    repo = "faugus-launcher";
    rev = version;
    hash = "sha256-KBe8JXKuhn5jMlKEDnZgvWcZXdnxgx2k+pIwcDdQDRw=";
  };

  pyproject = false;
  doCheck = false;

  nativeBuildInputs = [
    gettext # msgfmt, appelé par languages/compile-translations.sh à l'install
    gobject-introspection
    makeWrapper
    meson
    ninja
    pkg-config
    wrapGAppsHook4
  ];

  buildInputs = [
    glib-networking # TLS pour la WebView (connexion Epic/GOG en https)
    gtk4
    hicolor-icon-theme
    libadwaita
    libmanette
    webkitgtk_6_0 # gi.require_version("WebKit", "6.0") dans launcher.py
  ];

  propagatedBuildInputs = pythonDeps;

  postPatch = ''
    substituteInPlace faugus-launcher \
      --replace-fail "/usr/bin/python3" "${python3Packages.python}/bin/python3"

    # Le refactor 2.x centralise les paths UMU dans path_manager.py.
    substituteInPlace faugus/path_manager.py \
      --replace-fail "UMU_RUN = PathManager.user_data('faugus-launcher/umu-run')" "UMU_RUN = '${lib.getExe umu-launcher}'"

    # legendary / gogdl : chemins du store au lieu de ~/.local/share/faugus-launcher/
    substituteInPlace faugus/path_manager.py \
      --replace-fail "LEGENDARY = PathManager.user_data('faugus-launcher/legendary')" "LEGENDARY = '${lib.getExe legendary-gl}'" \
      --replace-fail "GOGDL = PathManager.user_data('faugus-launcher/gogdl')" "GOGDL = '${lib.getExe gogdl}'"

    # Plus de téléchargement/mise à jour des binaires legendary et gogdl
    substituteInPlace faugus/components.py \
      --replace-fail "    version = get_latest_tag(LEGENDARY_VERSION_API)" "    return" \
      --replace-fail "    version = get_latest_tag(GOGDL_VERSION_API)" "    return"

    ${lsfgSubstitutions}
  '';

  patches = [
  ];

  dontWrapGApps = true;

  postFixup = ''
    wrapProgram $out/bin/faugus-launcher \
      "''${gappsWrapperArgs[@]}" \
      --set TZ ":/etc/localtime" \
      --prefix PYTHONPATH : "$out/${python3Packages.python.sitePackages}:${pythonPath}" \
      --prefix XDG_DATA_DIRS : "$out/share" \
      --suffix PATH : ${lib.makeBinPath [
        coreutils
        icoextract
        xdg-utils
      ]}
  '';

  meta = with lib; {
    description = "Simple and lightweight app for running Windows games using UMU-Launcher";
    homepage = "https://github.com/Faugus/faugus-launcher";
    license = licenses.mit;
    mainProgram = "faugus-launcher";
    platforms = platforms.linux;
  };
}
