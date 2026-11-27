# Home Manager configuration for desktop services and applications
{
  config,
  pkgs,
  inputs,
  ...
}: let
  servicesDir = ../../linux-desktop/dot-local/services;
  mkPWA = {
    name,
    url,
    icon,
    categories ? ["Network"],
  }: {
    inherit name categories;
    exec = "${pkgs.brave}/bin/brave --app=${url} --class=${pkgs.lib.toLower name}";
    icon = icon;
  };

  # mkCliApp = {name, cmd}:  {
  #   inherit name; 
  #   type = "Application";
  #   terminal = false;
  #   exec = "${pkgs.kitty}/bin/kitty  ${cmd}";
  # };

  mkApp = {
    name,
    appImage,
    args ? "",
    icon ? null,
  }: {
    inherit name icon;
    type = "Application";
    terminal = false;
    exec = "${pkgs.appimage-run}/bin/appimage-run ${appImage} ${args}";
  };

in {
  imports = [
    inputs.vicinae.homeManagerModules.default
  ];

  config = {
    services.syncthing = {
      enable = true;
    };

    services.vicinae = {
      enable = true;
      systemd = {
        enable = true;
        autoStart = true;
        environment = {
          USE_LAYER_SHELL = "1";
        };
      };
    };

    systemd.user.services = {
      # Lock screen before sleep. Skipped while Noctalia runs (Hyprland): it locks
      # before suspend itself, so this would double-lock.
      lock-before-sleep = {
        Unit = {
          Description = "Lock screen before sleep";
          Before = ["sleep.target"];
        };
        Service = {
          Type = "oneshot";
          ExecCondition = "${pkgs.bash}/bin/sh -c '! ${pkgs.procps}/bin/pgrep -x noctalia'";
          ExecStart = "${pkgs.swaylock}/bin/swaylock -f";
        };
        Install = {
          WantedBy = ["sleep.target"];
        };
      };

      wallpaper = {
        Unit = {
          PartOf = ["graphical-session.target"];
          After = ["graphical-session.target"];
        };
        Service = {
          Type = "simple";
          ExecStart = "${servicesDir}/wallpaper/run";
          Restart = "on-failure";
          RestartSec = 3;
        };
        Install = {
          WantedBy = ["graphical-session.target"];
        };
      };

      cliphist = {
        Unit = {
          PartOf = ["graphical-session.target"];
          After = ["graphical-session.target"];
          ConditionEnvironment = "WAYLAND_DISPLAY";
        };
        Service = {
          Type = "simple";
          ExecStart = "${servicesDir}/cliphist/run";
          Restart = "on-failure";
          RestartSec = 3;
        };
        Install = {
          WantedBy = ["graphical-session.target"];
        };
      };

      color-scheme-watch = {
        Unit = {
          PartOf = ["graphical-session.target"];
          After = ["graphical-session.target"];
        };
        Service = {
          Type = "simple";
          ExecStart = "${servicesDir}/color-scheme-watch/run";
          Restart = "on-failure";
          RestartSec = 3;
        };
        Install = {
          WantedBy = ["graphical-session.target"];
        };
      };

      # waybar = {
      #   Unit = {
      #     Description = "Waybar status bar";
      #     PartOf = ["graphical-session.target"];
      #     After = ["graphical-session.target"];
      #   };
      #   Service = {
      #     Type = "simple";
      #     ExecStart = "${servicesDir}/waybar/run";
      #     Restart = "always";
      #     RestartSec = 3;
      #   };
      #   Install = {
      #     WantedBy = ["graphical-session.target"];
      #   };
      # };

      mako = {
        Unit = {
          Description = "Mako notification daemon";
          PartOf = ["graphical-session.target"];
          After = ["graphical-session.target"];
          ConditionEnvironment = "WAYLAND_DISPLAY";
        };
        Service = {
          Type = "simple";
          ExecStart = "${servicesDir}/mako/run";
          Restart = "always";
          RestartSec = 3;
        };
        Install = {
          WantedBy = ["graphical-session.target"];
        };
      };

      ollama = {
        Unit = {
          Description = "Ollama AI service";
          After = ["network.target"];
        };
        Service = {
          Type = "simple";
          ExecStart = "${pkgs.ollama-cuda}/bin/ollama serve";
          Restart = "always";
          RestartSec = 3;
        };
        Install = {
          WantedBy = ["default.target"];
        };
      };
    };

    # home.pointerCursor = {
    #   gtk.enable = true;
    #   x11.enable = true;
    #   name = "apple-cursor";
    #   size = 48;
    #   package = pkgs.stdenv.mkDerivation {
    #     pname = "apple-cursor";
    #     version = "2.0.1";
    #     src = pkgs.fetchFromGitHub {
    #       owner = "ful1e5";
    #       repo = "apple_cursor";
    #       rev = "v2.0.1";
    #       sha256 = "sha256-gWdumtTFeTOu//APtaf255v9Hx61H1KtCfWZ39wPkFo=";
    #     };
    #     installPhase = ''
    #       mkdir -p $out/share/icons/apple
    #       cp -r * $out/share/icons/apple/
    #     '';
    #   };
    # };

    # home.pointerCursor = let
    #   getFrom = url: hash: name: {
    #     gtk.enable = true;
    #     x11.enable = true;
    #     name = name;
    #     size = 48;
    #     package = pkgs.runCommand "moveUp" {} ''
    #       mkdir -p $out/share/icons
    #       ln -s ${pkgs.fetchzip {
    #         url = url;
    #         hash = hash;
    #       }} $out/share/icons/${name}
    #     '';
    #   };
    # in
    #   getFrom
    #   "https://github.com/ful1e5/fuchsia-cursor/releases/download/v2.0.0/Fuchsia-Pop.tar.gz"
    #   "sha256-BvVE9qupMjw7JRqFUj1J0a4ys6kc9fOLBPx2bGaapTk="
    #   "Fuchsia-Pop";

    home.packages = with pkgs;
      [
        # Terminal emulators
        kitty
        ghostty

        # Screen locker
        swaylock

        # Desktop environment components
        fuzzel
        tofi
        zenity

        waybar
        swaybg
        wtype
        clipse
        cliphist
        apple-cursor
        pkg-config

        inputs.noctalia.packages.${system}.default

        # GUI file managers & utilities
        nautilus
        gnome-font-viewer
        loupe

        # Browsers etc
        firefox
        brave
        ungoogled-chromium
        qutebrowser

        # Password managers
        _1password-cli
        _1password-gui
        # bitwarden-desktop

        # Creative apps
        gimp
        digikam
        (blender.override { cudaSupport = true; })
        darktable
        # Krita forces XWayland (xcb) by default, where pen coordinates are
        # scaled against the whole multi-monitor X screen: brush centre drifts
        # from the Cintiq pen tip toward the edges. Native Wayland fixes it.
        (symlinkJoin {
          name = "krita-wayland";
          paths = [krita];
          nativeBuildInputs = [makeWrapper];
          postBuild = ''
            wrapProgram $out/bin/krita --set QT_QPA_PLATFORM wayland
          '';
        })

        # Communication
        discord
        beeper

        # Other apps
        ollama-cuda
        obsidian
        cider-2
        syncthing
        nextcloud-client
        wl-mirror
        appimage-run
        figma-linux
        transmission_4
        sox

        # libraries, file formats
        libheif
        pnpm
      ];

    fonts.fontconfig = {
      enable = true;
      defaultFonts = {
        serif = ["Noto Serif"];
        sansSerif = ["Noto Sans"];
        monospace = ["Rec Mono Linear"];
      };
    };

    programs.starship.enable = true;

    # Global flatpak override: nix-wrapped launchers (vicinae) export
    # QT_PLUGIN_PATH pointing at nixpkgs Qt. Flatpaks with host filesystem
    # access (OBS) then load e.g. nixpkgs' Qt 6.10 libxdg-shell.so into their
    # own Qt 6.11 and segfault in QWaylandXdgSurface::requestActivate.
    # Managed here, so `flatpak override --user` (global) can no longer edit it.
    xdg.dataFile."flatpak/overrides/global".text = ''
      [Environment]
      QT_PLUGIN_PATH=
      NIXPKGS_QT6_QML_IMPORT_PATH=

      [Context]
      unset-environment=QT_PLUGIN_PATH;NIXPKGS_QT6_QML_IMPORT_PATH;
    '';

    # PhotoCraft (egui/winit) doesn't bind zwp_tablet_v2, and Hyprland's
    # fallback for such clients only emulates pointer motion (no frame, no
    # button) — pen taps on the Cintiq never click. XWayland converts the
    # tablet to core pointer events, so force X11. fallback-x11 must be
    # dropped too, or flatpak withholds DISPLAY.
    xdg.dataFile."flatpak/overrides/ai.storyteller.photocraft".text = ''
      [Context]
      sockets=x11;!wayland;!fallback-x11;
    '';

    xdg.desktopEntries = {
      # reminder: there is ./icons/get-icon.sh <url>

      devdocs = mkPWA {
        name = "Feedbin";
        url = "https://devdocs.com";
        icon = ./icons/devdocs.io.png;
      };

      feedbin = mkPWA {
        name = "Feedbin";
        url = "https://feedbin.com";
        icon = ./icons/feedbin.com.png;
      };

      excalidraw = mkPWA {
        name = "Excalidraw";
        url = "https://excalidraw.com";
        icon = ./icons/excalidraw.com.png;
      };

      whatsapp = mkPWA {
        name = "WhatsApp";
        url = "https://web.whatsapp.com";
        icon = ./icons/web.whatsapp.com.png;
      };

      fastmail = mkPWA {
        name = "Fastmail";
        url = "https://app.fastmail.com/";
        icon = ./icons/fastmail.com.png;
      };

      calendar = mkPWA {
        name = "Calendar";
        url = "https://app.fastmail.com/calendar/";
        icon = ./icons/fastmail.com.png;
      };

      notion = mkPWA {
        name = "Notion";
        url = "https://notion.so/";
        icon = ./icons/notion-logo.png;
      };

      notion-calendar = mkPWA {
        name = "Notion Calendar";
        url = "https://calendar.notion.so/";
        icon = ./icons/notion-logo.png;
      };

      tidewave = mkApp {
        name = "Tidewave";
        appImage = "${config.home.homeDirectory}/.local/bin/tidewave-app-amd64.AppImage";
      };

      polypane = mkApp {
        name = "Polypane";
        appImage = "${config.home.homeDirectory}/.local/bin/Polypane.AppImage";
      };

      tableplus = mkApp {
        name = "TablePlus";
        appImage = "${config.home.homeDirectory}/.local/bin/TablePlus-x64.AppImage";
      };

      livebook = mkApp {
        name = "Livebook";
        appImage = "${config.home.homeDirectory}/.local/bin/Livebook-linux-amd64.AppImage";
      };

      horse = mkApp {
        name = "Horse";
        appImage = "${config.home.homeDirectory}/.local/bin/Horse-0.75.2-x64.AppImage";
      };

      t3code = mkApp {
        name = "T3 Code";
        appImage = "${config.home.homeDirectory}/.local/bin/T3-Code.AppImage";
        args = "--enable-unsafe-webgpu --enable-webgpu-developer-features";
        icon = ./icons/t3code.png;
      };

      # via the wrapper, which picks the newest Handy_*.AppImage
      handy = {
        name = "Handy";
        type = "Application";
        terminal = false;
        exec = "${config.home.homeDirectory}/.local/bin/handy";
        icon = ./icons/handy.png;
      };

      btop = {
        name = "btop";
        type = "Application";
        terminal = false;
        exec = "${pkgs.kitty}/bin/kitty -e ${pkgs.btop}/bin/btop";
      };

      bluetui = {
        name = "bluetui";
        type = "Application";
        terminal = false;
        exec = "${pkgs.kitty}/bin/kitty -e ${pkgs.bluetui}/bin/bluetui";
      };
    };
  };
}
