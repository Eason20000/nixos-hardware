{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.hardware.pagani;
in
{
  options.hardware.pagani = {
    enable = lib.mkEnableOption "OnePlus 13T (pagani) mainline Linux hardware support";

    kernelPackage = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      default = null;
      description = ''
        Override the pagani linux-perpetua kernel package, for example while
        bringing up a local kernel tree.  When null the pinned package from
        this profile is used.
      '';
    };

    firmwarePackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      description = ''
        Locally supplied firmware packages (stock ADSP, WCN7860/ath12k,
        touch, etc.).  Firmware binaries are not redistributable and are not
        part of this profile.
      '';
    };

    initrdFirmwarePaths = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = import ./initrd-firmware-paths.nix;
      description = ''
        Firmware paths (relative to `hardware.firmware`'s `lib/firmware`)
        copied into the initrd.  The pagani kernel has built-in ADSP and
        WCN7860/ath12k drivers, so their firmware must be available before
        switch-root.  Only applied when `firmwarePackages` is non-empty.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    nixpkgs.hostPlatform = lib.mkDefault "aarch64-linux";

    boot.kernelPackages = lib.mkDefault (
      pkgs.linuxPackagesFor (
        if cfg.kernelPackage != null then cfg.kernelPackage else pkgs.callPackage ./kernel.nix { }
      )
    );

    hardware.firmware = lib.mkAfter cfg.firmwarePackages;

    boot.initrd.extraFirmwarePaths = lib.mkIf (
      cfg.firmwarePackages != [ ]
    ) cfg.initrdFirmwarePaths;
  };
}
