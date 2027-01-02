{ pkgs, lib ? pkgs.lib }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "0b818b92eeb814e3ee8f26c6ee664355016f6d89";
  hash = "sha256-Y7lL5jiNfh7nGoF9K6+S/hvzrKx3jLlNK91Dmo8q3ws=";
}
