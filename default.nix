pkgs:
{
  desktop = ./desktop;
  auth = pkgs.runCommand "niri-auth-ui" { } ''
    mkdir -p "$out"
    cp ${./auth}/*.qml ${./desktop}/Theme.qml ${./desktop}/Daylight.qml ${./desktop}/Language.qml "$out/"
    cp -r ${./desktop/locales} "$out/locales"
  '';
}
