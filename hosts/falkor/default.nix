# MacBookAir6,1: the 11" 2013 air. 4GB, a haswell, broadcom wifi that
# only wl drives
{ inputs, ... }:
{
  imports = [
    inputs.nixos-hardware.nixosModules.apple-macbook-air-6
    ../../modules/broadcom-sta.nix
    ./hardware.nix
  ];

  networking.hostName = "falkor";
  aurynix.lowMemory = true;
  # its disk, from ls -l /dev/disk/by-id on the air. until it's here,
  # disko refuses to install it
  # disko.devices.disk.main.device = "/dev/disk/by-id/...";

  services.thermald.enable = true;
  # TLP's names: _ON_AC, _ON_BAT, and _ON_SAV for power-saver. what's
  # not here is TLP's default
  services.tlp.settings = {
    # --- CPU (Haswell, intel_pstate passive / intel_cpufreq, no HWP) ---
    # 'powersave' in passive mode = pinned at min freq; use schedutil.
    CPU_SCALING_GOVERNOR_ON_AC = "schedutil";
    CPU_SCALING_GOVERNOR_ON_BAT = "schedutil";
    # Without HWP this sets the Energy Performance Bias (EPB) MSR.
    CPU_ENERGY_PERF_POLICY_ON_BAT = "power";
    # Turbo (1.4 -> 2.7GHz) costs a lot of heat on a 15W fanned chassis.
    # Set to 1 if the desktop feels sluggish on battery.
    CPU_BOOST_ON_AC = 1;
    CPU_BOOST_ON_BAT = 0;

    # --- Intel HD 5000 (200-1000MHz) ---
    INTEL_GPU_MIN_FREQ_ON_BAT = 200;
    INTEL_GPU_MAX_FREQ_ON_BAT = 600;
    INTEL_GPU_BOOST_FREQ_ON_BAT = 600;
    # on the mains, the whole range back: tlp leaves the battery's caps in
    # place otherwise, until a reboot
    INTEL_GPU_MIN_FREQ_ON_AC = 200;
    INTEL_GPU_MAX_FREQ_ON_AC = 1000;
    INTEL_GPU_BOOST_FREQ_ON_AC = 1000;

    # --- PCIe ---
    # 'powersave' is the safe choice. Try 'powersupersave' and watch dmesg
    # for wl / thunderbolt errors.
    PCIE_ASPM_ON_BAT = "powersave";

    # --- Runtime PM ---
    # TLP's defaults, and the wl blob, which has no runtime-PM support.
    RUNTIME_PM_DRIVER_DENYLIST = "amdgpu mei_me nouveau nvidia xhci_hcd wl";

    # --- USB ---
    # Uncomment if the internal keyboard/trackpad lags after idle:
    #USB_DENYLIST="05ac:0290"

    # --- Radios ---
    DEVICES_TO_DISABLE_ON_BAT_NOT_IN_USE = "bluetooth";

    # --- Battery ---
    # Apple SMC: START/STOP_CHARGE_THRESH_BAT0 are not supported.
  };
}
