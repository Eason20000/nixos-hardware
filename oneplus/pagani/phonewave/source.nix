{ pkgs }:

# Keep this in sync with pagani-flake/mainline/versions.lock.
pkgs.buildPackages.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "a4b3ecb51602f17fa9c04006683d49f3f501d81f";
  hash = "sha256-42bWA+zTYqvfJZea2BLQ3KUIzlTJ2ZvZQ3nQ5hbUQg0=";
}
