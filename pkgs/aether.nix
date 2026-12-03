{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  wrapGAppsHook3,
  webkitgtk_4_1,
  gtk3,
  glib,
  gdk-pixbuf,
  libsoup_3,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "aether";
  version = "4.29.8";

  src = fetchurl {
    url = "https://github.com/omacom/aether/releases/download/v${finalAttrs.version}/aether_${finalAttrs.version}_amd64.deb";
    hash = "sha256-7hACXDhSKJ4DXBso3+WGqwcVsGRDdk2P0mCdphKC6Wk=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    wrapGAppsHook3
  ];

  buildInputs = [
    webkitgtk_4_1
    gtk3
    glib
    gdk-pixbuf
    libsoup_3
  ];

  dontConfigure = true;
  dontBuild = true;

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x $src .
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -a usr/* $out/
    runHook postInstall
  '';

  meta = {
    description = "Extract wallpaper colors and apply cohesive desktop themes";
    homepage = "https://github.com/omacom/aether";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "aether";
  };
})
