# everything that isn't the desktop: boot, nix, the clock and keyboard,
# the network, power, and the user. upstream's defaults wherever they'll
# do: what's here is what differs, or what NixOS leaves off
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.aurynix;
in
{
  options.aurynix = {
    user = lib.mkOption {
      type = lib.types.str;
      default = "oxff";
      description = "The one user, logged in at boot.";
    };
    lowMemory = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Under 8GB of RAM: a swapfile behind zram, and librewolf's low-RAM prefs.";
    };
  };

  config = {
    # systemd-boot lists the last 10 generations: hold space at boot for
    # the menu, and pick an older one if a rebuild broke something
    boot.loader.systemd-boot = {
      enable = true;
      configurationLimit = 10;
      editor = false;
    };
    boot.loader.efi.canTouchEfiVariables = true;
    boot.loader.timeout = lib.mkDefault 1;
    # every magic sysrq key, so a hung machine can still be brought
    # down cleanly: alt+sysrq, then r e i s u b, slowly
    boot.kernel.sysctl."kernel.sysrq" = 1;

    nix.settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      trusted-users = [ "@wheel" ];
    };
    # old generations go after a month; the boot menu's ten stay until then
    nix.gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
    nix.optimise.automatic = true;

    # uk keys, english the british way, london. the console's keymap and
    # the desktop's layout both come from xkb, so the passphrase is
    # typed the same at the disk prompt and the lock screen
    time.timeZone = lib.mkDefault "Europe/London";
    i18n.defaultLocale = lib.mkDefault "en_GB.UTF-8";
    services.xserver.xkb.layout = lib.mkDefault "gb";
    console = {
      useXkbConfig = true;
      earlySetup = true;
      packages = [ pkgs.terminus_font ];
      font = lib.mkDefault "ter-v16b";
    };

    # wifi and ethernet, nmtui to pick a network
    networking.networkmanager.enable = true;

    # memory: compressed swap in RAM first, and on small machines a
    # swapfile behind it for when that's full
    zramSwap.enable = true;
    swapDevices = lib.mkIf cfg.lowMemory [
      {
        device = "/var/lib/swapfile";
        size = 4 * 1024;
      }
    ];

    # power: the button suspends, holding it powers off
    services.logind.settings.Login = {
      HandlePowerKey = "suspend";
      HandlePowerKeyLongPress = "poweroff";
    };
    # on a battery: power off at 7%, cleanly, rather than die mid-write
    # at 0%, warning at 20% and 10%. by percentage: the time left lurches
    # about on old batteries
    services.upower = {
      enable = true;
      usePercentageForPolicy = true;
      percentageLow = 20;
      percentageCritical = 10;
      percentageAction = 7;
      criticalPowerAction = "PowerOff";
    };
    # firmware updates from lvfs: fwupdmgr refresh && fwupdmgr update
    services.fwupd.enable = true;
    hardware.enableRedistributableFirmware = true;

    # the space-cadet layout: the keys where they belong
    services.udev.extraHwdb = builtins.readFile ./90-sc-kbd.hwdb;

    users.users.${cfg.user} = {
      isNormalUser = true;
      extraGroups = [
        "wheel"
        "networkmanager"
        "video"
      ];
    };

    # the release this was first installed with: what NixOS keeps state
    # compatible with. not the version running: leave it be
    system.stateVersion = lib.mkDefault "26.11";
  };
}
