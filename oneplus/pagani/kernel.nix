{
  lib,
  pkgs,
  ...
}:

let
  # Frozen pagani kernel from Eason20000/linux-perpetua branch pagani/v7.3
  # (tag pagani-v7.3-m4-clean).  Keep this in sync with
  # pagani-flake/mainline/versions.lock; this profile intentionally pins an
  # exact commit because the fork carries device support not yet upstream.
  version = "7.3.7";
  rev = "f30a764cf4b01476d0f89a6286055dc2b76366bb";

  src = pkgs.fetchFromGitHub {
    owner = "Eason20000";
    repo = "linux-perpetua";
    inherit rev;
    hash = "sha256-73kGUgv46xV4LWh5Jj60R8CJDih+MUqG47mJzfv5p5A=";
  };
in
pkgs.linuxManualConfig {
  pname = "linux-pagani";
  inherit version src;
  modDirVersion = version;

  # Generated with `devices/config pagani` at the pinned commit and stored
  # alongside this profile; regenerate it when bumping `rev`.
  configfile = ./kernel.config;

  # linux-perpetua is built with LLVM/clang (no GCC-specific config).
  stdenv = pkgs.llvmPackages_21.stdenv;
  extraMakeFlags = [ "LLVM=1" ];

  extraMeta = {
    platforms = lib.platforms.aarch64;
    maintainers = [ ];
  };
}
