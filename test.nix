# nix flake check: the desktop in a VM, booted and looked at. the disk
# isn't disko's here: the test framework brings its own
{ pkgs, self }:
pkgs.testers.runNixOSTest {
  name = "aurynix";
  nodes.machine =
    { ... }:
    {
      imports = [
        self.inputs.home-manager.nixosModules.home-manager
        self.inputs.moonchild.nixosModules.default
        ./modules/system.nix
        ./modules/desktop.nix
      ];
      virtualisation.memorySize = 2048;
      # the VM's screen, for moonchild to draw on
      virtualisation.qemu.options = [ "-vga none -device virtio-gpu-pci" ];
    };

  testScript = ''
    machine.wait_for_unit("greetd.service")

    with subtest("moonchild at boot, without a password, and its bar"):
        machine.wait_until_succeeds("pgrep -u oxff -x moonchild")
        machine.wait_until_succeeds("pgrep -u oxff -x ivory")

    with subtest("a terminal opens"):
        machine.wait_until_succeeds("ls /run/user/1000/wayland-*")
        machine.succeed("su - oxff -c 'WAYLAND_DISPLAY=$(basename /run/user/1000/wayland-?) XDG_RUNTIME_DIR=/run/user/1000 foot -e true'")

    with subtest("librewolf: the default, with its policies and bookmarks"):
        machine.succeed("su - oxff -c 'xdg-mime query default x-scheme-handler/https' | grep -qx librewolf.desktop")
        machine.succeed("grep -rq 'Small Web' $(dirname $(readlink -f $(command -v librewolf)))/../lib/librewolf/distribution/policies.json")

    with subtest("dark, with emacs keys"):
        machine.succeed("su - oxff -c 'dconf read /org/gnome/desktop/interface/color-scheme' | grep -q prefer-dark")
        machine.succeed("su - oxff -c 'dconf read /org/gnome/desktop/interface/gtk-key-theme' | grep -q Emacs")

    with subtest("sound"):
        machine.wait_until_succeeds("pgrep -u oxff -x wireplumber", timeout=60)

    with subtest("upower powers off at 7%"):
        machine.succeed("grep -qx 'PercentageAction=7' /etc/UPower/UPower.conf")
  '';
}
