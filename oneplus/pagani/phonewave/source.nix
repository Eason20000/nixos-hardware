{ pkgs }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "7e71c79f9644059d609452fa9d024b3d5c750a59";
  hash = "sha256-dRiFTVguj5LU0n02V0SWx22TVzmcHWGAR46xK/+o2go=";
}
