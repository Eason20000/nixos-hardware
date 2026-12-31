{ pkgs }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "d94517670cc18105bbd9c393bac0c4510f8abc2b";
  hash = "sha256-reeT2EKdDlf2014ZzZeRG/Kvmy8ZoUVCmZ1UHZhrmoA=";
}
