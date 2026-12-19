{
  # The standard charge_control_end_threshold on BAT1 comes from the
  # cros_charge-control driver, which by default refuses to bind on Framework
  # laptops because their EC also has a custom charge limit (the BIOS setting).
  # Leave the BIOS charge limit at 100% so the two don't fight; the limit
  # itself is set in modules/nixos/services/power.nix.
  configurations.nixos.amateria.module.boot.extraModprobeConfig = ''
    options cros_charge-control probe_with_fwk_charge_control=1
  '';
}
