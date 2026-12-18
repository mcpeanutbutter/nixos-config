# Luciole, noctalia's native Wayland file manager, installed next to Nemo.
# Nemo stays the default for folders (xdg.nix) and GTK stays the file picker
# (niri.nix / umbriel.nix portals). Trash and remote folders use GVfs, which
# services/power.nix already enables. Colours: noctalia's built-in Luciole
# template writes ~/.config/luciole/colors.toml from the stylix palette
# (modules/home/noctalia/enable.nix); stylix has no Luciole target.
# Settings: ~/.config/luciole/config.toml via programs.luciole.settings
# (checked at build time); changes made in Luciole's own Settings are stored
# separately and win. Blur is the compositor's: Umbriel's packaged rule blurs
# every window, niri needs the rule in modules/home/desktop/niri/blur.nix.
{ inputs, ... }:
{
  flake.modules.homeManager.base.imports = [
    inputs.luciole.homeModules.default
    (
      { config, ... }:
      {
        programs.luciole = {
          enable = true;
          # Translucent window background, like the other stylix apps.
          settings.browser.background_opacity = config.stylix.opacity.applications;
        };
      }
    )
  ];
}
