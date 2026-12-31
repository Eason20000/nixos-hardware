{ pkgs }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "d7dcebdcea0858832bdc649b9df24020191dc9aa";
  hash = "sha256-uCYEtzl7Mofl0s0cBLyEAMtLovBMSi8obwVJAznT4cg=";
}
