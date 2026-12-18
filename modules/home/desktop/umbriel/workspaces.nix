{
  # Persistent named workspace, the Umbriel twin of niri's hub
  # (modules/home/desktop/niri/workspaces.nix). Declared in Nix because
  # amateria pins it to DP-3 (modules/hosts/amateria/displays.nix); the rules
  # that send Teams and Obsidian there are in user.toml.
  flake.modules.homeManager.base.programs.umbriel.workspaces.hub = { };
}
