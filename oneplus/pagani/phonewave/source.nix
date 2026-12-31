{ pkgs }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "59ca230d1edeeec9a241c489ba50f352d190e6f7";
  hash = "sha256-0SXtOC46y9ET0Lbo+8ke/m8+RUtPfBuO2xDpWYw4HN4=";
}
