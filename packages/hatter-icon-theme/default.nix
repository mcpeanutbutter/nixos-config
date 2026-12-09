{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  gtk3,
  rsync,
  hicolor-icon-theme,
}:

stdenvNoCC.mkDerivation {
  pname = "hatter-icon-theme";
  version = "unstable-2026-12-08";

  src = fetchFromGitHub {
    owner = "Mibea";
    repo = "Hatter";
    rev = "0ede7d32dfa88b9ab45a5c1aba364746b632c04c";
    hash = "sha256-m+XZpkQjgsfSJniUutnUnGovaQ0AXaBxbAtHuoNaLG4=";
  };

  nativeBuildInputs = [
    gtk3
    rsync
  ];

  propagatedBuildInputs = [ hicolor-icon-theme ];

  dontDropIconThemeCache = true;
  dontBuild = true;

  # Remove dangling symlinks (upstream has some broken cross-references)
  # before build.sh copies them and writes the icon caches.
  postPatch = ''
    find Hatter Building-blocks -xtype l -delete
    patchShebangs build.sh
  '';

  # Hatter plus its colour variants (Hatter-<Colour>, Hatter-Yaru-<Colour>),
  # which inherit Hatter and only override folders, devices and mimetypes.
  installPhase = ''
    runHook preInstall
    ./build.sh --all --dest $out/share/icons
    runHook postInstall
  '';

  meta = {
    description = "Hatter - rounded square icon theme, with colour variants";
    homepage = "https://github.com/Mibea/Hatter";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
  };
}
