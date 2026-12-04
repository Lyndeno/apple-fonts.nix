{
  font,
  stdenvNoCC,
  nerd-font-patcher,
}:
stdenvNoCC.mkDerivation {
  name = "${font.name}-nerd";
  dontUnpack = true;

  nativeBuildInputs = [nerd-font-patcher];

  buildPhase = ''
    runHook preBuild
    cp ${font.raw} ${font.file}
    nerd-font-patcher --no-progressbars -c -out patched ${font.file}
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/fonts/${font.dir}
    mv patched/* $out/share/fonts/${font.dir}/
    runHook postInstall
  '';
}
