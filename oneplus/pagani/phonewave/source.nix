{ pkgs }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "e181a94d6f9b26252975147a9d56966609cd0e95";
  hash = "sha256-z8DmAUR2s9b/E7hPhRG+pDiUV8gMShkXX88kIdBnNpw=";
}
