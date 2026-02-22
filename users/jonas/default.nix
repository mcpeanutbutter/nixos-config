{
  username = "jonas";
  fullName = "Jonas Schmoele";
  homeDirectory = "/home/jonas";
  hashedPassword = "***REMOVED***";
  ssh = {
    personalPrivateKey = "~/.ssh/id_ed25519_personal";
    workPrivateKey = "~/.ssh/id_ed25519_ingenium";
  };
  git = {
    name = "Jonas Schmoele";
    # Directory -> sops key suffix mapping for per-project email overrides
    emailOverrides = {
      personal = "~/projects/personal";
      work = "~/projects/work";
    };
  };
}
