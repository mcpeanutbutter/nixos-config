{ config, lib, ... }:
let
  user = config.user;
  gitPrefix = "users/${user.username}/git";
in
{
  # User-level secrets are decrypted by NixOS sops-nix with the host's key
  # (/var/lib/sops-nix/key.txt) into /run/secrets, owned by the user. Home
  # Manager has no sops-nix of its own, so the user age key is only needed to
  # edit secrets and stays passphrase-protected.
  flake.modules.nixos.base.sops.secrets =
    lib.genAttrs
      (
        [ "${gitPrefix}/default-identity" ]
        ++ map (name: "${gitPrefix}/${name}") (lib.attrNames user.git.emailOverrides)
      )
      (_: {
        owner = user.username;
      });

  flake.modules.homeManager.base.imports = [
    (
      { pkgs, ... }:
      {
        # The user key is `age -p` encrypted; sops runs this to get it and age
        # asks for the passphrase on the tty. `*jonas` is listed first in
        # .sops.yaml, so sops tries it first and prompts only once.
        home.sessionVariables.SOPS_AGE_KEY_CMD = "${pkgs.age}/bin/age -d ${user.homeDirectory}/.config/sops/age/keys.age";
      }
    )
  ];
}
