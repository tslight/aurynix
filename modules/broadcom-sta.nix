# the 2013 air's BCM4360: only broadcom's own wl drives it, and only if
# b43 and bcma stay away. unfree, and nixpkgs calls it insecure (old
# CVEs, never fixed): it's that or no wifi. the air, and the ISO
{ config, lib, ... }:
{
  boot.extraModulePackages = [ config.boot.kernelPackages.broadcom_sta ];
  boot.kernelModules = [ "wl" ];
  boot.blacklistedKernelModules = [
    "b43"
    "bcma"
    "ssb"
  ];
  nixpkgs.config = {
    allowUnfreePredicate = p: lib.getName p == "broadcom-sta";
    allowInsecurePredicate = p: lib.getName p == "broadcom-sta";
  };
}
