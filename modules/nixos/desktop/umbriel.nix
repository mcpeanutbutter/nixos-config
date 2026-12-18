{
  flake.modules.nixos.base.imports = [
    (
      { pkgs, ... }:
      {
        # Umbriel, noctalia's own compositor, as a second session next to niri
        # (noctalia-greeter lists it as "Umbriel"). Stable's NixOS module, but
        # 1.x from unstable: nixpkgs-stable still has a pre-1.0 snapshot.
        # User config: modules/home/desktop/umbriel/. Xwayland needs nothing
        # here: the package's binary wrapper puts its own Xwayland on PATH.
        programs.umbriel = {
          enable = true;
          package = pkgs.unstable.umbriel;
          portalPackage = pkgs.unstable.xdg-desktop-portal-umbriel;
        };

        # niri.nix makes gnome the default portal in portals.conf, which has no
        # ScreenCast backend outside niri/GNOME. A desktop-specific file in the
        # same directory wins over portals.conf, so this applies under Umbriel
        # only. Same contents as the packaged umbriel-portals.conf, plus the
        # Secret line Brave's keyring needs (see niri.nix).
        xdg.portal.config.umbriel = {
          default = [
            "umbriel"
            "gtk"
          ];
          "org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
          "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
        };
      }
    )
  ];
}
