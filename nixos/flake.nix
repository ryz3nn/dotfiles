{
  description = "Nixos configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    bluevein.url = "github:meowrch/BlueVein";

    wshowkeys = {
      url = "github:DreamMaoMao/wshowkeys";
      inputs.nixpkgs.follows = "nixpkgs"; # optional
    };
    antigravity-nix = {
      url = "github:jacopone/antigravity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "git+https://github.com/nix-community/lanzaboote.git?ref=refs/tags/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # 1. Capture inputs here using `@inputs`
  outputs = { self, nixpkgs, home-manager, bluevein, nixos-wsl, ... }@inputs: {
    nixosConfigurations = {
      amd-pc = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {inherit inputs; };
        modules = [
          inputs.lanzaboote.nixosModules.lanzaboote
          ./host/amd-pc
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            # 2. Pass inputs into Home Manager modules
            home-manager.extraSpecialArgs = { inherit inputs; };
            home-manager.users.derek = import ./modules/home.nix;
          }
          bluevein.nixosModules.default
          {
            services.bluevein.enable = true;
            services.bluevein.efiDevice = "/dev/disk/by-uuid/5204-DADB";
          }
        ];
      };

      laptop = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {inherit inputs; };
        modules = [
          ./host/laptop
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            # 2. Pass inputs here as well
            home-manager.extraSpecialArgs = { inherit inputs; };
            home-manager.users.derek = import ./modules/home.nix;
          }
        ];
      };

      wsl = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs; };
        modules = [
          nixos-wsl.nixosModules.default
          ./host/wsl
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = { inherit inputs; };
            home-manager.users.derek = import ./modules/home-wsl.nix;
          }
        ];
      };
    };
  };
}
