{
  description = "Muki's NixOS :3";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";

    agenix.url = "github:ryantm/agenix";
    agenix.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=v0.8.0";

    sidra.url = "github:wimpysworld/sidra";
    sidra.inputs.nixpkgs.follows = "nixpkgs";

    deploy-rs.url = "github:serokell/deploy-rs";
    deploy-rs.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      agenix,
      home-manager,
      nix-flatpak,
      sidra,
      deploy-rs,
      ...
    }:
    let
      system = "x86_64-linux";

      pkgs = import nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          chromium.enableWideVine = true;
        };
      };

      specialArgs = {
        inherit
          self
          home-manager
          agenix
          nix-flatpak
          sidra
          ;
      };

      mkHost =
        machineFile:
        (nixpkgs.lib.nixosSystem {
          inherit pkgs specialArgs;
          modules = [
            ./nix/machine/common.nix
            machineFile
          ];
        });

      mkNode = name: hostname: {
        inherit hostname;
        sshUser = "root";
        profiles.system = {
          user = "root";
          path = deploy-rs.lib.${system}.activate.nixos self.nixosConfigurations.${name};
        };
      };
    in
    {

      devShells.${system}.default = pkgs.mkShell {
        nativeBuildInputs = [
          deploy-rs.packages.${system}.default
          agenix.packages.${system}.default
        ];
      };

      nixosConfigurations = {
        albatross = mkHost ./nix/machine/albatross.nix;
        pariah = mkHost ./nix/machine/pariah.nix;
        fog = mkHost ./nix/machine/fog.nix;
      };

      deploy.nodes = {
        albatross = mkNode "albatross" "albatross";
        pariah = mkNode "pariah" "pariah";
        fog = mkNode "fog" "5.78.88.217";
      };

      checks = builtins.mapAttrs (_system: deployLib: deployLib.deployChecks self.deploy) deploy-rs.lib;

    };
}
