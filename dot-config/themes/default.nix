{ pkgs, lib }:
let
  mkTheme = import ./mkTheme.nix { inherit pkgs lib; };
  names = lib.attrNames (
    lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./.)
  );
in
lib.listToAttrs (
  map (name:
    let
      dir = ./. + "/${name}";
      palette = import (dir + "/palette.nix");
      wallpaper = dir + "/wallpaper";
      p = palette // lib.optionalAttrs (builtins.pathExists wallpaper) {
        inherit wallpaper;
      };
    in
    { inherit name; value = mkTheme name p; }
  ) names
)
