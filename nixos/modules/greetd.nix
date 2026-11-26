# greetd minimal display manager with tuigreet TUI greeter.
# Replaces GDM: GDM's greeter leaves its cursor in the NVIDIA cursor plane,
# and Hyprland (software cursors on the Blade) never clears it. tuigreet runs
# on a text VT, so no compositor touches the DRM planes before the session.
{
  config,
  lib,
  pkgs,
  ...
}: let
  # Same session list GDM showed (includes GNOME, which isn't linked into
  # /run/current-system/sw/share/wayland-sessions).
  sessions = config.services.displayManager.sessionData.desktops;
in {
  # gnome.nix enables GDM alongside the GNOME desktop.
  services.displayManager.gdm.enable = lib.mkForce false;

  services.greetd = {
    enable = true;
    useTextGreeter = true;
    settings.default_session.command = lib.concatStringsSep " " [
      "${pkgs.tuigreet}/bin/tuigreet"
      "--time --remember --remember-session --asterisks"
      "--sessions ${sessions}/share/wayland-sessions"
      "--xsessions ${sessions}/share/xsessions"
      "--cmd start-hyprland"
    ];
  };

  # GDM unlocked the GNOME keyring with the login password; keep that.
  security.pam.services.greetd.enableGnomeKeyring = true;
}
