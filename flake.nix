{
  description = "Portable home-manager config — works for whatever account runs it";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, ... }:
    let
      # Everything is read from the environment so a single config serves any
      # platform / account without enumeration. This is why switches need
      # `--impure` (currentSystem + getEnv are only populated in impure eval).
      system = builtins.currentSystem;        # aarch64-darwin, x86_64-linux, ...
      username = builtins.getEnv "USER";
      homeDirectory = builtins.getEnv "HOME";  # /Users/... on macOS, /home/... on Linux

      # opencode's bundle is bun-version sensitive: nixpkgs-unstable's bun
      # builds a binary that crashes on every prompt, and the derivation turns
      # upstream's bun guard into a warning, so it builds anyway. Pin the
      # known-good 1.3.13 by swapping the bun source.
      bun13 = {
        "x86_64-linux" = {
          asset = "bun-linux-x64-baseline.zip";
          hash = "sha256-nYokKSpwaAkCBdqsCloiP19pc29Sh+N7+I07QDHtx1A=";
        };
        "aarch64-linux" = {
          asset = "bun-linux-aarch64.zip";
          hash = "sha256-cLrkGzkIsKEg4eWMXIrzDnSvrjuNEbDT/djnh937SyI=";
        };
        "aarch64-darwin" = {
          asset = "bun-darwin-aarch64.zip";
          hash = "sha256-VGfj9l26Umuf6pjwzOBO+vwMY+Fpcz7Ce4dqOtMtoZA=";
        };
      }.${system} or (throw "opencode: no pinned bun source for ${system}");

      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        overlays = [
          (_final: prev: {
            opencode = prev.opencode.override {
              bun = prev.bun.overrideAttrs (_: {
                version = "1.3.13";
                src = prev.fetchurl {
                  url = "https://github.com/oven-sh/bun/releases/download/bun-v1.3.13/${bun13.asset}";
                  inherit (bun13) hash;
                };
              });
            };
          })
        ];
      };

      config = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        modules = [
          ./home.nix
          {
            home.username = username;
            home.homeDirectory = homeDirectory;
          }
        ];
      };
    in
    {
      # Switch with:  home-manager switch --flake ~/dotfiles#default --impure
      # (`${username}` alias also lets the bare `--flake ~/dotfiles` form resolve.)
      homeConfigurations = {
        default = config;
        ${username} = config;
      };
    };
}
