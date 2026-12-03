{
  flake.modules.homeManager.base.imports = [
    (
      { pkgs, ... }:
      {
        home.packages =
          with pkgs;
          let
            gdk = pkgs.google-cloud-sdk.withExtraComponents (
              with pkgs.google-cloud-sdk.components; [ gke-gcloud-auth-plugin ]
            );
          in
          [
            ansible
            ansible-lint
            clusterctl
            dbeaver-bin
            devenv
            drawio
            gdk
            godot
            gimp
            glab
            google-chrome
            handbrake
            htop
            inkscape
            jdk
            jetbrains.idea
            kind
            kubectl
            libreoffice
            libnotify
            lm_sensors
            mpv
            onefetch
            nixd
            nixfmt
            opentofu
            pdfarranger
            poetry
            postman
            qalculate-qt
            ripgrep
            s-tui
            slack
            stress-ng
            sysbench
            thunderbird
            uv
          ];
      }
    )
  ];
}
