{ inputs, ... }:
{
  flake.modules.nixos.base.nixpkgs.overlays = [
    # Expose the unstable channel as `pkgs.unstable.*`. Used selectively
    # for packages that need bleeding-edge versions (e.g. ty, zed LSPs).
    (final: _prev: {
      unstable = import inputs.nixpkgs-unstable {
        system = final.stdenv.hostPlatform.system;
        config.allowUnfree = true;
      };
    })

    # Custom-packages overlay (replaces the legacy overlays/default.nix
    # custom-packages entry).
    (final: prev: {
      # nixpkgs' snapshot (2026-01-15) predates schemes we use (mezcal, added
      # 2026-06-17). Drop once nixpkgs' base16-schemes is newer than this one.
      base16-schemes = prev.base16-schemes.overrideAttrs (_: {
        version = "0-unstable-2026-11-30";
        src = final.fetchFromGitHub {
          owner = "tinted-theming";
          repo = "schemes";
          rev = "6f92e2d42f1ecff784a7a7b2e1dc9da00a97b8b6";
          hash = "sha256-aN2/dKjE+lLJN/2z+igmUU17+df9ayfnqeqQqQsw80E=";
        };
      });

      # Hatter rounded-square icon theme (Hatter + Hatter-<Colour> variants).
      hatter-icon-theme = final.callPackage ../../../packages/hatter-icon-theme { };

      # Prebuilt roc nightly binary (newer than nixpkgs' pinned alpha).
      roc-nightly = final.callPackage ../../../packages/roc-nightly { };
    })

    # Claude Code with rolling-release packaging.
    inputs.claude-code-nix.overlays.default
  ];
}
