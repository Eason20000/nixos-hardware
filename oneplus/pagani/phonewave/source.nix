{ pkgs }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "924b91e6da53e846b21cd7a62a07e74bb8b58b94";
  hash = "sha256-Hi+JHfYksDb/D1/ajuiLk4CFDghGoPtzm81zPNht+8g=";
}
