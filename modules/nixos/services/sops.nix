{ inputs, ... }:
{
  flake.modules.nixos.base = {
    imports = [ inputs.sops-nix.nixosModules.sops ];

    sops.defaultSopsFile = ../../../secrets/secrets.yaml;
    # Dedicated post-quantum age key (`age-keygen -pq`), not derived from the
    # SSH host key: ssh-to-age can only produce classical X25519 keys.
    sops.age.keyFile = "/var/lib/sops-nix/key.txt";
    sops.age.sshKeyPaths = [ ];
    # Default imports the RSA host key as a GPG key; no secret is PGP-encrypted.
    sops.gnupg.sshKeyPaths = [ ];
  };
}
