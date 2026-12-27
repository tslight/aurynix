# the installer: NixOS's minimal ISO, with this flake on it, and wifi
# for the macbooks (nmtui, as installed). nix build .#iso
{
  inputs,
  pkgs,
  modulesPath,
  ...
}:
{
  imports = [
    (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix")
    ./modules/broadcom-sta.nix
  ];
  # no nixpkgs channel on it: the install's from the flake
  system.installer.channel.enable = false;

  # the flake, as it was when the ISO was built, at /etc/aurynix. its
  # inputs come from github at install, as the lock pins them
  environment.etc.aurynix.source = inputs.self;
  environment.systemPackages = [
    inputs.disko.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  nixpkgs.hostPlatform = "x86_64-linux";
}
