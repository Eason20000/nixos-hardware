{ pkgs }:

# Keep this in sync with pagani-flake/mainline/versions.lock.
pkgs.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "6a954a6f4b9957da0b55b72e3c18138f66da263f";
  hash = "sha256-PiA+la4XO+zqQpX6sKZhfzGekq1aGRMdST8xfaG/ikQ=";
}
