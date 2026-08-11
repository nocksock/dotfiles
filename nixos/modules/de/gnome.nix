# GNOME desktop environment
{
  pkgs,
  lib,
  ...
}: let
  inherit (lib.gvariant) mkEmptyArray type;
  # Super+1..8 focus workspace, Super+Ctrl+1..8 move window (matches hyprland)
  workspaceBinds = lib.listToAttrs (lib.concatMap (i: [
      {
        name = "switch-to-workspace-${toString i}";
        value = ["<Super>${toString i}"];
      }
      {
        name = "move-to-workspace-${toString i}";
        value = ["<Super><Control>${toString i}"];
      }
    ])
    (lib.range 1 8));
  # Super+1..9 launches favourites by default and would shadow the workspace binds
  clearAppSwitchBinds = lib.listToAttrs (map (i: {
      name = "switch-to-application-${toString i}";
      value = mkEmptyArray type.string;
    })
    (lib.range 1 9));
in {
  services.desktopManager.gnome.enable = true;
  services.displayManager.gdm.enable = true;
  environment.systemPackages = with pkgs; [
    gnome-tweaks
    gnomeExtensions.tiling-shell
    gnomeExtensions.dash-to-dock
    gnomeExtensions.caffeine
    gnomeExtensions.tiling-shell
    gnomeExtensions.appindicator
    gnomeExtensions.rounded-window-corners-reborn
    gnomeExtensions.bluetooth-battery-meter
    solaar
    adw-gtk3
    baobab
    gnome-tweaks
    mission-center
  ];

  programs.dconf.profiles.user.databases = [
    {
      lockAll = true; # prevents overriding
      settings = {
        # Matches hyprland input config: kb_layout eu, ctrl:nocaps
        # (altwin:swap_lalt_lwin is per-device on the internal razer kb in
        # hyprland; GNOME has no per-device xkb options, so it's global here)
        "org/gnome/desktop/input-sources" = {
          sources = [(lib.gvariant.mkTuple ["xkb" "eu"])];
          # xkb-options = ["ctrl:nocaps" "altwin:swap_lalt_lwin"];
          xkb-options = ["ctrl:nocaps"];
        };

        "org/gnome/shell" = {
          enabled-extensions = ["tilingshell@ferrarodomenico.com"];
        };

        "org/gnome/shell/extensions/tilingshell" = {
          enable-move-keybindings = true;
          # Focus with vim keys + arrows, like hyprland
          focus-window-left = ["<Super>h" "<Super>Left"];
          focus-window-right = ["<Super>l" "<Super>Right"];
          focus-window-up = ["<Super>k" "<Super>Up"];
          focus-window-down = ["<Super>j" "<Super>Down"];
          # Move windows with Super+Ctrl+vim keys
          # move-window-left = ["<Super><Control>h"];
          # move-window-right = ["<Super><Control>l"];
          # move-window-up = ["<Super><Control>k"];
          # move-window-down = ["<Super><Control>j"];
          # Super+V floats/centers in hyprland; untile is the closest match
          # untile-window = ["<Super>v"];
          # move-window-center = ["<Super>c"];
        };

        "org/gnome/desktop/wm/keybindings" =
          {
            close = ["<Super>q"];
            toggle-fullscreen = ["<Super>f"];
            switch-to-workspace-left = ["<Super>bracketleft"];
            switch-to-workspace-right = ["<Super>bracketright"];
            # Defaults that shadow the tilingshell focus/move binds
            minimize = mkEmptyArray type.string; # <Super>h
            maximize = mkEmptyArray type.string; # <Super>Up
            unmaximize = mkEmptyArray type.string; # <Super>Down
            # <Super>space input switching; shadows toggle-overview
            switch-input-source = mkEmptyArray type.string;
            switch-input-source-backward = mkEmptyArray type.string;
          }
          // workspaceBinds;

        # Fixed workspaces so Super+1..8 always works, like hyprland
        "org/gnome/mutter" = {
          dynamic-workspaces = false;
          # Workspaces span all monitors and switch together (GNOME
          # can't pin workspace numbers to monitors like hyprland does).
          # workspaces-only-on-primary = false;
        };
        "org/gnome/desktop/wm/preferences" = {
          num-workspaces = lib.gvariant.mkInt32 8;
        };

        "org/gnome/mutter/keybindings" = {
          # <Super>Left/Right edge tiling; tilingshell handles tiling
          toggle-tiled-left = mkEmptyArray type.string;
          toggle-tiled-right = mkEmptyArray type.string;
        };

        "org/gnome/shell/keybindings" =
          {
            # like hyprland Super+Space launcher
            toggle-overview = ["<Super>space"];
            # <Super>v notification tray; shadows untile-window
            toggle-message-tray = mkEmptyArray type.string;
          }
          // clearAppSwitchBinds;

        "org/gnome/settings-daemon/plugins/media-keys" = {
          # frees <Super>l for focus-right; matches hyprland lock bind
          screensaver = ["<Super><Shift>Delete"];
          custom-keybindings = ["/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/"];
        };
        "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0" = {
          name = "Terminal";
          command = "kitty";
          binding = "<Super>Return";
        };
      };
    }
  ];

  # Uncomment to disable unwanted GNOME components
  # services.gnome.core-apps.enable = false;
  # services.gnome.core-developer-tools.enable = false;
  # services.gnome.games.enable = false;
  # environment.gnome.excludePackages = with pkgs; [ gnome-tour gnome-user-docs ];
}
