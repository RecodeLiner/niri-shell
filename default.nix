pkgs:
{
  desktop = ./desktop;
  auth = pkgs.runCommand "niri-auth-ui" { } ''
    mkdir -p "$out"
    cp ${./auth}/*.qml ${./desktop}/Theme.qml ${./desktop}/Daylight.qml "$out/"
  '';

  trayCommand = steamRunning: pkgs.writeShellApplication {
    name = "game-stream-tray-command";
    runtimeInputs = [ pkgs.systemd ];
    text = ''
      [[ ''${1:-} == toggle ]] || exit 2
      ctl=(systemctl --user --no-ask-password)
      unit=game-stream.service
      state=$("''${ctl[@]}" show --property=ActiveState --value "$unit")

      case "$state" in
        active|reloading|refreshing)
          "''${ctl[@]}" stop "$unit"
          echo off ;;
        inactive|failed)
          if ${pkgs.lib.getExe steamRunning}; then
            echo steam-running
          else
            "''${ctl[@]}" start "$unit"
            echo on
          fi ;;
        *) exit 1 ;;
      esac
    '';
  };
}
