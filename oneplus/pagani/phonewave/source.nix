{ pkgs }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "17f81bae94a58c3d91db86c42f5ea0a3bb41d2ed";
  hash = "sha256-3k1vByw3Gr9xLKFsX04/sfQHlGVgGh5cJGiy34hmQ7Q=";
}
