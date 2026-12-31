{ pkgs }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "e703140abe144c875257aebaf1a827a05fd62838";
  hash = "sha256-pCqEKcYEx7KzK4P0mOUPzbBRgoULSxYIgy/IVC/0F3U=";
}
