{
  inputs = {
    nixpkgs.url     = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-scx.url  = "github:nixos/nixpkgs/staging-next";
    rust-overlay.url = "github:oxalica/rust-overlay";
    rust-overlay.inputs.nixpkgs.follows = "nixpkgs";
    # OpenBattlenet : épinglé sur un tag de release, bumpé par update-openbnet.yml
    openbnet.url = "github:GloriousEggroll/openbnet/v0.1.1";
    openbnet.inputs.nixpkgs.follows = "nixpkgs";
    openbnet.inputs.rust-overlay.follows = "rust-overlay";
  };

  outputs = { nixpkgs, nixpkgs-scx, rust-overlay, openbnet, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        overlays = [ rust-overlay.overlays.default ];
      };
      pkgs-scx = import nixpkgs-scx { inherit system; };

      # rustc stable latest — garanti >= 1.95 quel que soit le commit nixpkgs
      rustPlatform = pkgs.makeRustPlatform {
        cargo = pkgs.rust-bin.stable.latest.minimal;
        rustc = pkgs.rust-bin.stable.latest.minimal;
      };
    in {
      packages.x86_64-linux = {
        scxctl        = pkgs.callPackage ./pkgs/scxctl.nix { inherit rustPlatform; };
        faugus        = pkgs.callPackage ./pkgs/faugus/default.nix {};
        openlinkhub   = pkgs.callPackage ./pkgs/openlinkhub/default.nix {};
        epic-games-launcher = pkgs.callPackage ./pkgs/epic-games-launcher/default.nix {};
        scx           = pkgs-scx.scx;
        # Flake upstream, sans WPE WebKit (openbnet-full prend des heures à builder)
        openbnet      = openbnet.packages.${system}.openbnet;
      };
    };
}
