{ config, ... }:
let
  username = config.user.username;
in
{
  # Decrypted by NixOS sops-nix, owned by the user; see modules/home/core/sops.nix.
  flake.modules.nixos.work.sops.secrets = {
    # SSH host include comes from a separate sops file (ssh.yaml) — keeps
    # SSH-secret rotation independent of git emails.
    "work-config" = {
      sopsFile = ../../../secrets/ssh.yaml;
      owner = username;
    };
    "users/${username}/git/work".owner = username;
  };
}
