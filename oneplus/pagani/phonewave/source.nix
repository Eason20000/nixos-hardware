{ pkgs }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "284d50b811809e308ea3d96d90150f9796a1078e";
  hash = "sha256-X5lSpBMExHl04O96MyCYORLwfXdmNeFQr8wI8tl+E/0=";
}
