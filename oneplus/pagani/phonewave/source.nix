{ pkgs }:

let
  fetchPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };
in
fetchPkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "22cd9eae733d04734b98acb1b45f4d69dfb5cf9f";
  hash = "sha256-BSMO5NULyJSzn4YjtXRbOUtEGLInUx3X9erEH8cV51g=";
}
