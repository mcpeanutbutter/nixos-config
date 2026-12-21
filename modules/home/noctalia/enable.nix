{ config, ... }:
let
  hostsCfg = config.hosts;
in
{
  flake.modules.homeManager.noctalia.imports = [
    (
      {
        config,
        osConfig,
        lib,
        pkgs,
        ...
      }:
      {
        # Home Manager's own module (since release-26.11).
        programs.noctalia = {
          enable = true;
          # From unstable to match Umbriel (pkgs.unstable.umbriel 1.1.0), which
          # sends session-wide workspace ids ("ws-6"). Stable's 5.6.0 expects
          # "<output>:<n>" ids and so drops every window from the bar's taskbar
          # under Umbriel; 5.8.0 matches windows to a bar by their output.
          package = pkgs.unstable.noctalia;
          # Launched as a systemd user unit; see X-SwitchMethod below for why a
          # rebuild leaves it running.
          systemd.enable = true;

          # Only diffs against v5 defaults (https://docs.noctalia.dev/noctalia/configuration/shell/).
          # Colors, fonts, wallpaper default and popup opacities come from the
          # stylix `noctalia` target.
          settings = {
            shell = {
              # System avatar installed by modules/nixos/noctalia/greeter.nix.
              avatar_path = "/var/lib/AccountsService/icons/jonas";
              # Config is declarative; never open the first-run wizard.
              setup_wizard_enabled = false;
              # Bar-button panels drop next to the clicked widget instead of the bar centre.
              panel = {
                open_near_click_control_center = true;
                open_near_click_session = true;
              };
              # Push wallpaper + palette to noctalia-greeter (modules/nixos/noctalia/greeter.nix)
              # whenever they change; polkit lets our user do it without a prompt.
              greeter_sync.auto_sync = true;
              # Screenshots taken through noctalia (Umbriel's Print binds) land
              # where niri's do (screenshot-path in niri's config), named like
              # niri's plus noctalia's -region/-window/-desktop suffix. The
              # default is ~/Pictures/screenshot_<time>-region.png.
              screenshot = {
                directory = "${config.home.homeDirectory}/Pictures/Screenshots";
                filename_pattern = "Screenshot from %Y-%m-%d %H-%M-%S";
              };

              # The lock screen reuses these actions minus `lock` and
              # `lock_and_suspend` (lock_surface.cpp resolveSessionActions), so
              # the stock list leaves no way to suspend from the lock screen.
              # Respelling it swaps the default `lock_and_suspend` entry for a
              # `suspend` one with a `command` override: the built-in plain
              # suspend deliberately skips lock-before-sleep, while
              # `systemctl suspend` goes through logind's PrepareForSleep, where
              # noctalia locks first (lockscreen.lock_before_suspend) unless the
              # session is already locked. One button that behaves on both
              # surfaces. The other four entries are the upstream defaults — the
              # array replaces the default list wholesale.
              session.actions = [
                {
                  action = "lock";
                  shortcut = "1";
                }
                {
                  action = "logout";
                  shortcut = "2";
                }
                {
                  action = "suspend";
                  command = "systemctl suspend";
                  shortcut = "3";
                }
                {
                  action = "reboot";
                  shortcut = "4";
                }
                {
                  action = "shutdown";
                  variant = "destructive";
                  shortcut = "5";
                }
              ];
            };

            # Stylix owns GTK/Qt/terminal theming. Luciole is the exception:
            # stylix has no target for it, so noctalia's built-in template
            # writes ~/.config/luciole/colors.toml from the stylix palette
            # above (Luciole reloads it live).
            theme.templates = {
              enable_builtin_templates = true;
              builtin_ids = [ "luciole" ];
              enable_community_templates = false;
            };

            bar.default = {
              thickness = 40;
              # Same corner radius as niri windows (modules/home/desktop/niri/enable.nix).
              radius = 12;
              margin_edge = 24;
              margin_ends = 128;
              # Monospace bar; the shell-wide font (launcher, panels) stays stylix sans.
              font_family = config.stylix.fonts.monospace.name;
              # The stylix target sets dock/notification/osd opacity but not the bar.
              background_opacity = config.stylix.opacity.desktop;
              start = [
                "launcher"
                "spacer"
                "sysmon-cpu"
                "sysmon-temp"
                "sysmon-mem"
                "sysmon-net"
                "sysmon-up"
                "spacer"
                "workspaces"
                "spacer"
                "taskbar"
              ];
              center = [ "clock" ];
              end = [
                "media"
                "spacer"
                "notifications"
                "tray"
                "volume"
                "mic"
                "brightness"
                "battery"
                "network"
                "bluetooth"
                "nightlight"
                "caffeine"
                "control-center"
              ];
            };

            widget = {
              # Stock NixOS snowflake (transparent, fills the viewBox). The Hatter
              # variant is an app badge on a rounded square, so it renders small.
              # Image size is fixed at 16 px × bar scale; there is no per-widget size.
              launcher.custom_image = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
              # sysmon shows one statistic per instance; no gauge bar next to the value.
              sysmon-cpu = {
                type = "sysmon";
                stat = "cpu_usage";
                visualization = "none";
              };
              sysmon-temp = {
                type = "sysmon";
                stat = "cpu_temp";
                visualization = "none";
              };
              sysmon-mem = {
                type = "sysmon";
                stat = "ram_used";
                visualization = "none";
              };
              sysmon-net = {
                type = "sysmon";
                stat = "net_rx";
                visualization = "none";
              };
              sysmon-up = {
                type = "sysmon";
                stat = "net_tx";
                visualization = "none";
              };
              # Gaps between widget groups (no pills in v5).
              spacer.length = 12;
              # Named workspaces (modules/home/desktop/niri/workspaces.nix) read
              # as "HUB"; unnamed ones fall back to their index.
              workspaces = {
                label_source = "name";
                max_label_chars = 3;
              };
              taskbar = {
                # Icons are 16 px × icon_scale regardless of bar thickness.
                icon_scale = 1.5;
                item_spacing = 0;
                only_active_workspace = true;
              };
              clock.format = "{:%H:%M} · {:%a, %b %d}";
              media.hide_when_no_media = true;
              tray = {
                drawer = true;
                hide_passive = false;
              };
              mic = {
                type = "volume";
                device = "input";
              };
            };

            location = {
              address = "Vienna";
              # Fixed times instead of computed sun times. Each is the midpoint
              # of a hard-coded 60 min fade: night 20:00→21:00, day 06:00→07:00.
              custom_schedule = true;
              sunset = "20:30";
              sunrise = "06:30";
            };
            nightlight.enabled = true;

            # Every behavior needs an explicit `action`; without it noctalia logs
            # "idle behavior 'x' ignored: needs an action" and drops it — which
            # is why nothing locked or slept after the v5 migration. `timeout`
            # runs from idle start; `locked_timeout` re-arms at lock time (so
            # suspend lands at 300 + 600 = 15 min) and falls back to `timeout`
            # when unset. Same policy on AC and battery — caffeine is the escape
            # hatch when the machine has to stay awake.
            idle.behavior = {
              lock = {
                action = "lock";
                timeout = 300;
              };
              screen-off = {
                action = "screen_off";
                timeout = 300;
                # Re-blank shortly after waking an already-locked screen.
                locked_timeout = 30;
              };
              # lock_before_suspend defaults to true, so this locks first.
              # Off on hosts with idleSuspend = false (modules/meta/hosts.nix).
              suspend = lib.mkIf hostsCfg.${osConfig.networking.hostName}.idleSuspend {
                action = "suspend";
                timeout = 900;
                locked_timeout = 600;
              };
            };

            # Show the wallpaper as-is behind the login box: no blur (default
            # 0.5) and no darkening tint (default 0.3). One lock/unlock effect
            # instead of a random pick of six, at 450 ms instead of 1500.
            lockscreen = {
              blur_intensity = 0.0;
              tint_intensity = 0.0;
              transition = [ "zoom" ];
              transition_duration = 450;
            };

            wallpaper = {
              directory = "/home/jonas/Pictures/Wallpapers";
              transition = [ "fade" ];
              automation = {
                enabled = true;
                interval_seconds = 1800;
              };
            };
            # Blurred wallpaper copy placed in niri's overview backdrop
            # (layer-rule in niri-glue.nix).
            backdrop.enabled = true;
          };
        };

        # Don't restart noctalia on rebuild. Every Brave crash since 2026-09
        # landed within 1-2s of sd-switch restarting this unit (noctalia also
        # segfaults on the way out). config.toml changes hot-reload anyway; a
        # new noctalia package takes effect at next login.
        systemd.user.services.noctalia.Unit.X-SwitchMethod = "keep-old";

        # Auto-enabled by stylix.autoEnable; explicit so the wiring is grep-able.
        stylix.targets.noctalia.enable = true;
      }
    )
  ];
}
