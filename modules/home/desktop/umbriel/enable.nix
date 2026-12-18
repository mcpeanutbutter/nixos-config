{ inputs, ... }:
{
  flake.modules.homeManager.base.imports = [
    # Upstream HM module: programs.umbriel.settings -> ~/.config/umbriel/config.toml.
    inputs.umbriel.homeModules.default
    (
      {
        config,
        osConfig,
        lib,
        pkgs,
        ...
      }:
      let
        cfg = config.programs.umbriel;
        colors = config.lib.stylix.colors;
        tomlType = (pkgs.formats.toml { }).type;
        # The packaged config minus its bare-Super launcher bind (Mod+D opens
        # the launcher instead, user.toml).
        # Umbriel 1.1.0 has no `"unbind"` yet, and an included bind can only be
        # overridden, not removed. Fails the build if upstream changes the line,
        # so the removal can't silently stop working.
        packagedConfig = pkgs.runCommand "umbriel-packaged-config.toml" { } ''
          src=${osConfig.programs.umbriel.package}/share/umbriel/config.toml
          grep -q '^"Mod" = ' "$src" || {
            echo "umbriel: bare \"Mod\" bind not found in $src" >&2
            exit 1
          }
          sed '/^"Mod" = /d' "$src" > "$out"
        '';
      in
      {
        # Named workspaces, keyed by name like niri-flake's. A [[workspace]]
        # TOML list can't be patched per host, an attrset can (amateria pins
        # hub to DP-3 in modules/hosts/amateria/displays.nix).
        options.programs.umbriel.workspaces = lib.mkOption {
          type = lib.types.attrsOf tomlType;
          default = { };
          description = "Named workspaces, rendered as [[workspace]] entries.";
        };

        # Out-of-store symlink into the repo checkout: edit in place, Umbriel
        # reloads on save, no rebuild needed, changes tracked in git.
        config.xdg.configFile."umbriel/user.toml".source =
          config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/modules/home/desktop/umbriel/user.toml";

        config.programs.umbriel = {
          enable = true;
          # The package comes from the NixOS module (modules/nixos/desktop/umbriel.nix);
          # null also keeps the flake's own from-source build out of the closure.
          package = null;

          settings = {
            # Umbriel reads exactly one file, and its [keybinds] table is the
            # whole bind set. Included files apply in order, this file last;
            # tables merge by key (later wins), [[window_rule]] lists accumulate.
            # 1. the packaged defaults, so every upstream bind and rule stays;
            # 2. user.toml, hand-tuned binds/rules/look, live-reloaded on save.
            # This file only holds what Nix computes (stylix, per-host values).
            include.files = [
              "${packagedConfig}"
              "${config.xdg.configHome}/umbriel/user.toml"
            ];

            workspace = lib.mkIf (cfg.workspaces != { }) (
              lib.mapAttrsToList (name: ws: { inherit name; } // ws) cfg.workspaces
            );

            input.keyboard = {
              layout = "us";
              variant = "altgr-intl";
              options = "caps:escape";
            };

            input.cursor = {
              theme = config.stylix.cursor.name;
              size = config.stylix.cursor.size;
            };

            # Electron apps under Wayland.
            environment.NIXOS_OZONE_WL = "1";

            colors = {
              background = "#${colors.base00}";
              text_primary = "#${colors.base05}";
              text_muted = "#${colors.base04}";
              accent_primary = "#${colors.base0D}";
              accent_secondary = "#${colors.base0B}";
              warning = "#${colors.base0A}";
              error = "#${colors.base08}";
              # Shadow geometry is in user.toml.
              # Black at noctalia's [shell.shadow] alpha (0.55) × desktop opacity,
              # the same as niri's shadow.
              shadow =
                let
                  alpha = builtins.floor (0.55 * config.stylix.opacity.desktop * 255 + 0.5);
                in
                "#000000${lib.fixedWidthString 2 "0" (lib.toHexString alpha)}";
              # No gradient borders in Umbriel: niri's blue->green focus ring
              # becomes plain blue; unfocused windows show no border, like niri.
              border = {
                focused = "#${colors.base0D}";
                unfocused = "#00000000";
              };
            };
          };
        };
      }
    )
  ];
}
