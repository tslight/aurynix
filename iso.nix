# the installer: NixOS's minimal ISO, with this flake on it, and wifi
# for the macbooks. nix build .#iso
{
  self,
  inputs,
  config,
  lib,
  pkgs,
  modulesPath,
  ...
}:
{
  imports = [ (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix") ];

  # the flake, as it was when the ISO was built: install from it offline
  # of github, with /etc/aurynix as the flake
  environment.etc.aurynix.source = self;
  environment.systemPackages = [
    inputs.disko.packages.${pkgs.stdenv.hostPlatform.system}.default
    pkgs.git
  ];

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # nmtui for wifi, as on the installed system
  networking.wireless.enable = lib.mkForce false;
  networking.networkmanager.enable = true;
  # the 2013 air's BCM4360 only works with wl, which nothing else claims
  # if b43 and bcma stay away (hosts/air says why it's allowed)
  boot.extraModulePackages = [ config.boot.kernelPackages.broadcom_sta ];
  boot.blacklistedKernelModules = [
    "b43"
    "bcma"
    "ssb"
  ];
  nixpkgs.config = {
    allowUnfreePredicate = p: lib.getName p == "broadcom-sta";
    allowInsecurePredicate = p: lib.getName p == "broadcom-sta";
  };
  nixpkgs.hostPlatform = "x86_64-linux";
}
