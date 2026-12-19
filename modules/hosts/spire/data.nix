{ inputs, ... }:
{
  hosts.spire = {
    system = "x86_64-linux";
    theme = "gruvbox-material-dark-hard";
    stateVersion = "25.11";
    subpixelLayout = "none"; # OLED display
    # Idle only locks and blanks. On 2026-12-19 an ACPI wakeup aborted an
    # idle S3 suspend, systemd-sleep fell back to s2idle (no S0ix on this
    # board), and the machine sat "asleep" with the GPU fans at full speed.
    idleSuspend = false;
    # AMD desktop with no host-specific nixos-hardware module — aggregate the
    # cpu/gpu/ssd modules into one deferredModule via imports.
    hardwareModule = {
      imports = with inputs.nixos-hardware.nixosModules; [
        common-cpu-amd
        common-gpu-amd
        common-pc-ssd
      ];
    };
  };
}
