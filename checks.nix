{ pkgs ? import <nixpkgs> { } }:
let
  shell = import ./. pkgs;
in
pkgs.runCommand "niri-shell-check" { } ''
  test -s ${shell.desktop}/mountains.svg
  test -s ${shell.desktop}/shell.qml
  test -s ${shell.auth}/shell.qml
  test -s ${shell.auth}/lock.qml
  for file in ${shell.desktop}/*.qml ${shell.auth}/*.qml; do
    ${pkgs.qt6.qtdeclarative}/bin/qmlformat --ignore-settings "$file" >/dev/null
  done
  touch "$out"
''
