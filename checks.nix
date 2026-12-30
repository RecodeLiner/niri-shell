{ pkgs ? import <nixpkgs> { } }:
let
  shell = import ./. pkgs;
in
pkgs.runCommand "niri-shell-check" {
  env.LANG = "C.UTF-8";
} ''
  test -s ${shell.desktop}/mountains.svg
  test -s ${shell.desktop}/mountains-light.svg
  for file in shell AppBrowser FavoriteStrip StatusButton TaskStrip; do
    test -s "${shell.desktop}/$file.qml"
  done
  test -s ${shell.auth}/shell.qml
  test -s ${shell.auth}/lock.qml
  for dir in ${shell.desktop} ${shell.auth}; do
    test -s "$dir/Language.qml"
    test -s "$dir/ResumeClock.qml"
    test -s "$dir/CapsIndicator.qml"
    test -s "$dir/NiriEvents.qml"
    test -s "$dir/locales/en.json"
    for file in "$dir"/locales/*.json; do
      ${pkgs.jq}/bin/jq -e 'type == "object" and all(.[]; type == "object" and all(.[]; type == "string" and length > 0))' "$file" >/dev/null
    done
  done
  for file in ${shell.desktop}/*.qml ${shell.auth}/*.qml; do
    ${pkgs.qt6.qtdeclarative}/bin/qmlformat --ignore-settings "$file" >/dev/null
  done
  touch "$out"
''
