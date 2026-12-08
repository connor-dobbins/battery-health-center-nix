{
  description = "Nix package + NixOS module for Battery Health Center (github:arios4k/battery-health-center)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # Upstream source, pinned to a release tag. To update: change the tag, then
    # `nix flake update battery-health-center-src`.
    battery-health-center-src = {
      url = "github:arios4k/battery-health-center/v0.7.0";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, battery-health-center-src }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: rec {
        battery-health-center = pkgs.callPackage ./package.nix { src = battery-health-center-src; };
        default = battery-health-center;
      });

      overlays.default = final: _prev: {
        battery-health-center = final.callPackage ./package.nix { src = battery-health-center-src; };
      };

      nixosModules = rec {
        battery-health-center = import ./module.nix self;
        default = battery-health-center;
      };
    };
}
