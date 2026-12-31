{ pkgs }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "6b9f9492c93838b9a6508b5b6837595b8ee28877";
  hash = "sha256-hqiRgv0DRDn6zZB8ZcRwIZ4FTq+t8ZxlOkoO9y9NKTc=";
}
