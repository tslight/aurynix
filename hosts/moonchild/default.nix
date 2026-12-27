# a qemu VM, for trying the install before a real machine
{ lib, modulesPath, ... }:
{
  imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];

  networking.hostName = "moonchild";
  disko.devices.disk.main.device = "/dev/vda";
  # the console on the serial line too, last so it gets the passphrase
  # prompt: a VM run headless (-nographic) is typed into there
  boot.kernelParams = [
    "console=tty0"
    "console=ttyS0,115200"
  ];
  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}
