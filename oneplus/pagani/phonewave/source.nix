{ pkgs }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "6d87000c91531eb4897b5f7beeb7ce55443c4f94";
  hash = "sha256-Bmb+AW0DaDezfQXtESla81re+G1yJj58abqGgFuS/D4=";
}
