{ pkgs }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "9c120732bcf40614bd316bc6c288fcc8b1359ced";
  hash = "sha256-noiND226WZQcOWwh76BJlvTeXttzS2zXzLmRsj7b5JU=";
}
