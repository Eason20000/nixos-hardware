{ pkgs }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "08316e3f30d5f5c3fb1f5c43421138069bc47951";
  hash = "sha256-jAEmGRy/ulrnRxw6hx8L1bra/765Sge3spe3kVeitZA=";
}
