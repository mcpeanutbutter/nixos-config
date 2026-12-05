{ config, ... }:
let
  workEmailSecret = "users/${config.user.username}/git/work";
in
{
  flake.modules.homeManager.work.imports = [
    (
      { osConfig, ... }:
      {
        programs.git.includes = [
          {
            path = osConfig.sops.secrets.${workEmailSecret}.path;
            condition = "gitdir:~/projects/work/";
          }
        ];
      }
    )
  ];
}
