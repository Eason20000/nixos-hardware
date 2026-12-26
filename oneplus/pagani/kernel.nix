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

  # Use fetchgit rather than fetchFromGitHub: the hash below is the NAR hash
  # of the exact git tree at this commit (verified against the frozen M4
  # source extraction).  GitHub's generated tarball produced a different
  # unpacked hash on the builder, so pin the git checkout directly.
  src = pkgs.fetchgit {
    url = "https://github.com/Eason20000/linux-perpetua.git";
    inherit rev;
    hash = "sha256-73kGUgv46xV4LWh5Jj60R8CJDih+MUqG47mJzfv5p5A=";
  };

  llvm = pkgs.llvmPackages_21;
  lld = lib.getExe' llvm.lld "ld.lld";
  hostLld = lib.getExe' llvm.bintools "ld.lld";
  clang = lib.getExe llvm.clang;
  clangxx = "${llvm.clang}/bin/clang++";
  llvmAr = lib.getExe' llvm.llvm "llvm-ar";
  llvmNm = lib.getExe' llvm.llvm "llvm-nm";
  llvmStrip = lib.getExe' llvm.llvm "llvm-strip";
  llvmObjcopy = lib.getExe' llvm.llvm "llvm-objcopy";
  llvmObjdump = lib.getExe' llvm.llvm "llvm-objdump";
  llvmReadelf = lib.getExe' llvm.llvm "llvm-readelf";
in
(pkgs.linuxManualConfig {
  pname = "linux-pagani";
  inherit version src;
  modDirVersion = version;

  # Generated with `devices/config pagani` at the pinned commit and stored
  # alongside this profile; regenerate it when bumping `rev`.
  configfile = ./kernel.config;

  # linux-perpetua is built with LLVM/clang (no GCC-specific config).
  # nixpkgs' kernel common-flags.nix passes explicit CC/LD/HOSTCC/... make
  # command-line variables that override the kernel Makefile's LLVM=1
  # defaults; append the expected LLVM 21 tools last so they win.  Keep
  # target CC from nixpkgs (unwrapped clang) and add lld to PATH for
  # LLVM=1's -fuse-ld=lld host links.
  stdenv = llvm.stdenv;
  extraMakeFlags = [
    "LLVM=1"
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
}).overrideAttrs (old: {
  # llvm.bintools provides the Nix-wrapped ld.lld (adds rpaths to host tools
  # such as certs/extract-cert); keep raw lld only for the target LD below.
  nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ llvm.bintools ];
})
