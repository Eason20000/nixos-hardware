{ pkgs, lib ? pkgs.lib }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "04405c63f5cd165c63f9b2817b6bcddbed14ef72";
  hash = "sha256-FWVXSbAnwBVb8kWab8lapr0qsrGa2s6dWscneUxnDPo=";
}
