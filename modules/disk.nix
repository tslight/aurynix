# the disk, for disko: it partitions, encrypts, formats and mounts from
# this, and NixOS mounts from it at boot, by partition label. one disk,
# called main: each host names its own, by-id, so the disk wiped at
# install is never a usb stick that came up as sda
{
  disko.devices.disk.main = {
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
