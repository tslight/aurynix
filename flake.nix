{
  description = "aurynix: a moonchild desktop, the NixOS way";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # the desktop: programs.moonchild, from moonchild's own flake, with
    # its bar. pinned in flake.lock like everything else: nix flake
    # update moonchild ivory moves them on
    ivory = {
      url = "github:tslight/ivory";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    moonchild = {
      url = "github:tslight/moonchild";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.ivory.follows = "ivory";
    };
  };

  outputs =
    { self, nixpkgs, ... }@inputs:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      lib = nixpkgs.lib;

      # a machine: aurynix, plus its own hosts/<hostname>
      host =
        name:
        lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [
            self.nixosModules.default
            ./hosts/${name}
          ];
        };
    in
    {
      # the installer: nix build .#iso
      packages.${system}.iso = self.nixosConfigurations.iso.config.system.build.isoImage;

      nixosModules.default = {
        imports = [
          inputs.home-manager.nixosModules.home-manager
          inputs.disko.nixosModules.disko
          inputs.moonchild.nixosModules.default
          ./modules/system.nix
          ./modules/desktop.nix
          (import ./modules/disk.nix { inherit lib; })
        ];
      };

      # the disk, for the install: disko --flake .#disk --argstr device /dev/sdX
      diskoConfigurations.disk = import ./modules/disk.nix;

      nixosConfigurations = {
        # by hostname, so nixos-rebuild finds its own: --flake .
        falkor = host "falkor"; # MacBookAir6,1
        freefall = host "freefall"; # MacBookPro11,4
        moonchild = host "moonchild"; # a qemu VM

        iso = lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [ ./iso.nix ];
        };
      };

      # nix flake check: the desktop, booted in a VM and looked at
      checks.${system} = {
        vm = import ./test.nix { inherit pkgs self; };
        # the install, from an empty disk to the desktop
        install = import ./test-install.nix { inherit pkgs self; };
      };

      formatter.${system} = pkgs.nixfmt-tree;
    };
}
