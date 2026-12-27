# MacBookPro11,4: the 15" 2015 pro, intel graphics only. 16GB, a
# haswell, a retina screen
{ inputs, ... }:
{
  imports = [
    inputs.nixos-hardware.nixosModules.apple-macbook-pro-11-4
    inputs.nixos-hardware.nixosModules.common-pc-laptop
    ./hardware.nix
  ];

  networking.hostName = "freefall";
  disko.devices.disk.main.device = "/dev/disk/by-id/ata-APPLE_SSD_SM0256G_S29CNYBH556382";
  # the console's font, big enough for a retina screen
  console.font = "ter-v32b";

  services.thermald.enable = true;
  # TLP's names: _ON_AC, _ON_BAT, and _ON_SAV for power-saver. what's
  # not here is TLP's default
  services.tlp.settings = {
    # --- CPU (Haswell i7-4770HQ, intel_pstate passive / intel_cpufreq, no HWP) ---
    # 'powersave' in passive mode = pinned at 800MHz, 'performance' = pinned
    # at the cap. schedutil scales with load.
    CPU_SCALING_GOVERNOR_ON_AC = "schedutil";
    CPU_SCALING_GOVERNOR_ON_BAT = "schedutil";
    # Without HWP this sets the Energy Performance Bias (EPB) MSR.
    CPU_ENERGY_PERF_POLICY_ON_BAT = "power";
    # Caps as a share of 3.4GHz: 85% = ~2.9GHz, 50% = ~1.7GHz. Raise
    # _ON_BAT if the desktop feels sluggish.
    CPU_MAX_PERF_ON_AC = 85;
    CPU_MAX_PERF_ON_BAT = 50;
    CPU_MAX_PERF_ON_SAV = 50;

    # --- Iris Pro 5200 (200-1200MHz) ---
    # 300MHz is tight for compositing 2880x1800; raise to 500-600 if
    # animations or video stutter on battery.
    INTEL_GPU_MIN_FREQ_ON_BAT = 200;
    INTEL_GPU_MAX_FREQ_ON_BAT = 300;
    INTEL_GPU_BOOST_FREQ_ON_BAT = 300;
    # on the mains, the whole range back: tlp leaves the battery's caps in
    # place otherwise, until a reboot
    INTEL_GPU_MIN_FREQ_ON_AC = 200;
    INTEL_GPU_MAX_FREQ_ON_AC = 1200;
    INTEL_GPU_BOOST_FREQ_ON_AC = 1200;

    # --- PCIe ---
    # Revert to 'powersave' if dmesg shows brcmfmac or thunderbolt errors.
    PCIE_ASPM_ON_BAT = "powersupersave";

    # --- USB ---
    # Uncomment if the internal keyboard/trackpad lags after idle:
    #USB_DENYLIST="05ac:0274"

    # --- Radios ---
    DEVICES_TO_DISABLE_ON_BAT_NOT_IN_USE = "bluetooth";

    # --- Battery ---
    # Apple SMC: START/STOP_CHARGE_THRESH_BAT0 are not supported.
  };
}
