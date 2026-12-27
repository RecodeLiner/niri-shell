pkgs:
{
  desktop = ./desktop;

  # Expose only the authentication UI and its shared components before login.
  auth = pkgs.linkFarm "niri-auth-ui" {
    "shell.qml" = ./auth/shell.qml;
    "lock.qml" = ./auth/lock.qml;
    "AuthPanel.qml" = ./auth/AuthPanel.qml;
    "AuthRoot.qml" = ./auth/AuthRoot.qml;
    "CapsIndicator.qml" = ./desktop/CapsIndicator.qml;
    "NiriEvents.qml" = ./desktop/NiriEvents.qml;
    "Theme.qml" = ./desktop/Theme.qml;
    "Daylight.qml" = ./desktop/Daylight.qml;
    "ResumeClock.qml" = ./desktop/ResumeClock.qml;
    "Language.qml" = ./desktop/Language.qml;
    locales = ./desktop/locales;
  };
}
