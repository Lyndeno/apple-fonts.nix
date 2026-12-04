{
  lib,
  runCommand,
  p7zip,
  python3,
  fontDefs,
}:
runCommand "fonts.lock.json" {
  nativeBuildInputs = [
    p7zip
    (python3.withPackages (p: [p.fonttools]))
  ];
} ''
  ${lib.concatMapStrings (f: ''
      mkdir ${f.name}
      pushd ${f.name} >/dev/null
      7z x ${f.input} >/dev/null
      [ -f 'Payload~' ] || 7z x './*/${f.pkgName}' >/dev/null
      7z x -tcpio 'Payload~' >/dev/null
      popd >/dev/null
    '')
    fontDefs}
  python3 ${./scripts/gen-font-lock.py} \
    ${lib.concatMapStringsSep " " (f: "${f.name} ${f.name}/Library/Fonts") fontDefs} > $out
''
