{ pkgs }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "a512f02ca6df9d0cf8e9cff57b47c813c7129c05";
  hash = "sha256-I54vKVObr0aMYy7nK6W4JDz8MAXNOEIt92IXQDL8IjE=";
}
