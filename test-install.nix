# nix flake check: the install, as the README does it, offline. an
# installer VM runs the moonchild host's disko and nixos-install onto an
# empty disk; then the disk is booted, through UEFI and systemd-boot, the
# passphrase typed, and the desktop looked at. as nixpkgs tests its own
# installer (nixos/tests/installer.nix)
{ pkgs, self }:
let
  pass = "fantasia";
  host = self.nixosConfigurations.moonchild;
  # what's installed: the moonchild host, plus the test driver's way in
  # (the backdoor shell), which the real install hasn't. no EFI variables:
  # the installer VM has none, and systemd-boot's fallback
  # (EFI/BOOT/BOOTX64.EFI) is what a fresh firmware finds
  installed = host.extendModules {
    modules = [
      (
        { lib, modulesPath, ... }:
        {
          imports = [ (modulesPath + "/testing/test-instrumentation.nix") ];
          boot.loader.efi.canTouchEfiVariables = lib.mkForce false;
        }
      )
    ];
  };
  # disko, given the passphrase in a file rather than asking for it.
  # only the formatting reads it: the installed system's the same
  disko =
    (host.extendModules {
      modules = [
        { disko.devices.disk.main.content.partitions.luks.content.passwordFile = "/tmp/pass"; }
      ];
    }).config.system.build.formatMount;
  # both VMs on the same disk: vda, as hosts/moonchild says
  common = {
    virtualisation.diskImage = "./target.qcow2";
    virtualisation.diskSize = 20 * 1024;
    virtualisation.memorySize = 2048;
    virtualisation.cores = 2;
  };
in
pkgs.testers.runNixOSTest {
  name = "aurynix-install";

  nodes.installer =
    { lib, ... }:
    {
      imports = [ common ];
      # its own root on a small second disk, leaving vda to install to
      virtualisation.emptyDiskImages = [ 1024 ];
      virtualisation.rootDevice = "/dev/vdb";
      virtualisation.fileSystems."/".autoFormat = true;
      nix.enable = true;
      environment.systemPackages = [ pkgs.cryptsetup ];
      nix.settings.substituters = lib.mkForce [ ];
      # no network in the build: what's installed must be here already
      system.extraDependencies = [
        installed.config.system.build.toplevel
        disko
      ];
    };

  nodes.target = {
    imports = [ common ];
    virtualisation.useBootLoader = true;
    virtualisation.useEFIBoot = true;
    virtualisation.useDefaultFilesystems = false;
    virtualisation.efi.keepVariables = false;
    virtualisation.fileSystems."/" = {
      device = "/dev/disk/by-label/unused";
      fsType = "ext4";
    };
    # a screen, for moonchild to draw on
    virtualisation.qemu.options = [ "-vga none -device virtio-gpu-pci" ];
  };

  testScript = ''
    installer.start()
    installer.wait_for_unit("multi-user.target")

    with subtest("disko: partition, encrypt, format, mount"):
        installer.succeed("echo -n ${pass} > /tmp/pass")
        installer.succeed("${disko}/bin/disko-format-mount")
        installer.succeed("findmnt /mnt/boot && findmnt /mnt")
        installer.succeed("cryptsetup status root | grep -q LUKS2")

    with subtest("nixos-install"):
        installer.succeed("nixos-install --system ${installed.config.system.build.toplevel} --no-root-passwd --no-channel-copy >&2")
        installer.succeed("nixos-enter --root /mnt -c 'echo oxff:${pass} | chpasswd'")
        installer.succeed("test -e /mnt/boot/EFI/BOOT/BOOTX64.EFI")
        installer.succeed("umount -R /mnt && cryptsetup close root && sync")
        installer.shutdown()

    # the same machine, booting from its disk this time
    target.state_dir = installer.state_dir
    target.start()

    with subtest("systemd-boot, then the passphrase"):
        target.wait_for_console_text("passphrase for")
        target.send_console("${pass}\n")
        target.wait_for_unit("multi-user.target")
        target.succeed("bootctl status | grep -q systemd-boot")
        target.succeed("findmnt -no FSTYPE / | grep -qx ext4")
        target.succeed("lsblk -no FSTYPE /dev/vda2 | grep -qx crypto_LUKS")

    with subtest("moonchild, without a password, and its bar"):
        target.wait_until_succeeds("pgrep -u oxff -x moonchild")
        target.wait_until_succeeds("pgrep -u oxff -x ivory")

    with subtest("generation 1, to roll back to after the next"):
        target.succeed("test $(readlink /nix/var/nix/profiles/system) = system-1-link")

    target.shutdown()
  '';
}
