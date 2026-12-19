{ lib, ... }:
{
  options.hosts = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          system = lib.mkOption {
            type = lib.types.str;
            description = "Nixpkgs system tuple, e.g. \"x86_64-linux\".";
          };

          theme = lib.mkOption {
            type = lib.types.str;
            description = "Base16 scheme name passed to Stylix.";
          };

          stateVersion = lib.mkOption {
            type = lib.types.str;
            description = "NixOS state version for the host.";
          };

          subpixelLayout = lib.mkOption {
            type = lib.types.enum [
              "rgb"
              "bgr"
              "vrgb"
              "vbgr"
              "none"
            ];
            description = "fontconfig subpixel.rgba layout (per-host because monitor types vary).";
          };

          idleSuspend = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = ''
              Whether noctalia suspends the machine after the idle timeout.
              When false the screen still locks and blanks, but the machine
              stays awake (manual suspend from the session menu still works).
            '';
          };

          hardwareModule = lib.mkOption {
            type = lib.types.deferredModule;
            description = ''
              nixos-hardware module (or a list-importing module) for this host's hardware.
              Accepts either a single module like `inputs.nixos-hardware.nixosModules.foo`
              or an aggregating `{ imports = [ ... ]; }` when multiple are needed.
            '';
          };
        };
      }
    );
    default = { };
    description = "Per-host metadata. Each host's data.nix populates one entry.";
  };
}
