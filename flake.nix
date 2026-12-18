{
  description = "NixOS configuration";

  inputs = {
    # Nixpkgs — qualified names only (no bare nixpkgs).
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-26.11";

    # Dendritic pattern: flake-parts + auto-import via import-tree
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs-stable";
    };
    import-tree.url = "github:vic/import-tree";

    # Home manager
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };

    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };
    nixvim = {
      url = "github:nix-community/nixvim/nixos-26.11";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };
    # master: the noctalia (v5) stylix target only exists there; stylix has
    # no release-26.11 branch yet.
    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };

    # Niri compositor
    niri.url = "github:sodiboo/niri-flake";

    # greetd greeter from the noctalia project; the shell syncs wallpaper +
    # palette into it.
    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };

    # Umbriel (noctalia's compositor), a second session next to niri. Used for
    # its Home Manager module only; the package and the NixOS module come from
    # nixpkgs (modules/nixos/desktop/umbriel.nix).
    umbriel = {
      url = "github:noctalia-dev/umbriel";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    # Luciole, noctalia's file manager (modules/home/programs/luciole.nix). Not
    # in nixpkgs: the package and its Home Manager module come from here. Built
    # locally (no binary cache); needs a C++23 toolchain, hence unstable.
    luciole = {
      url = "github:noctalia-dev/luciole";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    # Secrets management
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };

    # Declarative flatpaks; unused since brave returned to nixpkgs (see
    # modules/nixos/services/flatpak.nix). No nixpkgs input to follow.
    # nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";

    # Hardware-specific optimizations
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    # Claude Code
    claude-code-nix = {
      url = "github:sadjow/claude-code-nix";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };
  };

  outputs = inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules);
}
