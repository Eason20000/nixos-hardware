{ pkgs }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "aa971e8b695462a409926172f21356c1d7d89233";
  hash = "sha256-LDufy2hqfCIhbo5MyhIb/hwzmQF5uZMsU7T611c0L+Y=";
}
