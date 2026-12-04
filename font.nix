{
  name,
  pkgName,
  src,
  file,
  hash,
  lib,
  runCommand,
  stdenvNoCC,
  p7zip,
}: let
  # Fixed-output, so the store path only changes when the font itself does.
  raw = stdenvNoCC.mkDerivation {
    name = file;
    inherit src;
    nativeBuildInputs = [p7zip];
    outputHashMode = "flat";
    outputHash = hash;
    unpackPhase = ''
      runHook preUnpack
      7z x $src >/dev/null
      [ -f 'Payload~' ] || 7z x './*/${pkgName}' >/dev/null
      7z x -tcpio 'Payload~' './Library/Fonts/${file}' >/dev/null
      runHook postUnpack
    '';
    installPhase = ''
      runHook preInstall
      cp 'Library/Fonts/${file}' $out
      runHook postInstall
    '';
    dontFixup = true;
  };

  dir =
    if lib.hasSuffix ".otf" file
    then "opentype"
    else "truetype";
in
  runCommand name {
    passthru = {inherit raw file dir;};
  } ''
    mkdir -p $out/share/fonts/${dir}
    ln -s ${raw} $out/share/fonts/${dir}/${file}
  ''
