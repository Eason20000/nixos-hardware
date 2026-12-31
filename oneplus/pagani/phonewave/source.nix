{ pkgs }:

pkgs.buildPackages.fetchgit {
  url = "https://github.com/Eason20000/phonewave.git";
  rev = "868861a6e2d469b4279089ce88620a4ba61cc542";
  hash = "sha256-ZBMDHUvHqvnfbIcDF2gZPhuE/EYkCoCYbC99ZnkmQHg=";
}
