# the disk, for disko: it partitions, encrypts, formats and mounts from
# this, and NixOS mounts from it at boot, by partition label. which disk
# is wiped is said at install, never here (the README's step 3):
#   disko --flake /etc/aurynix#disk --argstr device /dev/sdX
{
  lib,
  device ? throw "which disk? disko ... --argstr device /dev/sdX",
  ...
}:
{
  disko.devices.disk.main = {
    device = lib.mkDefault device;
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          size = "1G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };
        # the rest, encrypted. the passphrase is asked for at install,
        # and at every boot
        luks = {
          size = "100%";
          content = {
            type = "luks";
            name = "root";
            settings.allowDiscards = true;
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/";
            };
          };
        };
      };
    };
  };
}
