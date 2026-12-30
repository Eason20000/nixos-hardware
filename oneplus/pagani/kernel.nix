{
  lib,
  pkgs,
  ...
}:

let
  # Pagani kernel from Eason20000/linux-perpetua (pagani/v7.3 plus
  # wip/pagani-bt-cellular for Bluetooth and modem bring-up), rebased onto
  # upstream perpetua/v7.3
  # (Linux 7.3.10).  Keep this in sync with pagani-flake/mainline/versions.lock;
  # this profile intentionally pins an exact commit because the fork carries
  # device support not yet upstream.
  version = "7.3.10";
  rev = "20ae4632f8a80347dd8e8fcad9a93ecb97d79616";

  # Use fetchgit rather than fetchFromGitHub: the hash below is the NAR hash
  # of the exact git tree at this commit (verified against the source
  # extraction).  GitHub's generated tarball produced a different unpacked
  # hash on the builder, so pin the git checkout directly.
  src = pkgs.fetchgit {
    url = "https://github.com/Eason20000/linux-perpetua.git";
    inherit rev;
    hash = "sha256-Cd/odrRaTT0ziOAzPqMx+iijDcaDnJzj/kqqvAIfjQs=";
  };

  # LLVM tools run on the build platform; clang/lld/llvm-ar are cross-capable
  # and process aarch64 objects from x86_64.  Host tools must come from the
  # build package set (x86_64 on cross builds, native otherwise).
  hostLlvm = pkgs.buildPackages.llvmPackages_21;
  lld = lib.getExe' hostLlvm.lld "ld.lld";
  hostLld = lib.getExe' hostLlvm.stdenv.cc.bintools "ld";
  clang = "${hostLlvm.stdenv.cc}/bin/clang";
  clangxx = "${hostLlvm.stdenv.cc}/bin/clang++";
  llvmAr = lib.getExe' hostLlvm.llvm "llvm-ar";
  llvmNm = lib.getExe' hostLlvm.llvm "llvm-nm";
  llvmStrip = lib.getExe' hostLlvm.llvm "llvm-strip";
  llvmObjcopy = lib.getExe' hostLlvm.llvm "llvm-objcopy";
  llvmObjdump = lib.getExe' hostLlvm.llvm "llvm-objdump";
  llvmReadelf = lib.getExe' hostLlvm.llvm "llvm-readelf";
in
pkgs.linuxManualConfig {
  pname = "linux-pagani";
  inherit version src;
  modDirVersion = version;

  # Generated with `devices/config pagani` at the pinned commit and stored
  # alongside this profile; regenerate it when bumping `rev`.
  configfile = ./kernel.config;

  # linuxManualConfig defaults `features` to {} in nixpkgs (unlike generic
  # kernels), so advertise the EFI stub feature needed by NixOS systemd-boot.
  features = {
    efiBootStub = true;
  };

  # linux-perpetua is built with LLVM/clang (no GCC-specific config).
  # nixpkgs' kernel common-flags.nix passes explicit CC/LD/HOSTCC/... make
  # command-line variables that override the kernel Makefile's LLVM=1
  # defaults; append the expected LLVM 21 tools last so they win.  Target CC
  # stays from nixpkgs (cross stdenv's unwrapped clang; Kbuild adds the
  # aarch64 target from ARCH=arm64).  Host tools are build-platform binaries.
  stdenv = pkgs.llvmPackages_21.stdenv;
  extraMakeFlags = [
    "LLVM=1"
    # Nix's clang 21 has no built-in 'lld' linker flavor; let HOSTCC use its
    # stdenv linker wrapper (which also adds rpaths to host tools), while the
    # kernel target is linked explicitly with ld.lld below.
    "KBUILD_HOSTLDFLAGS="
    "LD=${lld}"
    "AR=${llvmAr}"
    "NM=${llvmNm}"
    "STRIP=${llvmStrip}"
    "OBJCOPY=${llvmObjcopy}"
    "OBJDUMP=${llvmObjdump}"
    "READELF=${llvmReadelf}"
    "HOSTCC=${clang}"
    "HOSTCXX=${clangxx}"
    "HOSTAR=${llvmAr}"
    "HOSTLD=${hostLld}"
  ];

  extraMeta = {
    platforms = lib.platforms.aarch64;
    maintainers = [ ];
  };
}
