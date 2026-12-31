{ pkgs }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "af3205293dc3fb486920839ff1b55f31c42a4907";
  hash = "sha256-sFeo4OYNLflM+wPqI6GGGuCBHjoxjF0dEUGi94vBzYY=";
}
