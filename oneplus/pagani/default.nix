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
  imports = [ ./phonewave ];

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

    cellularInitrdFirmwarePaths = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = import ./cellular-initrd-firmware-paths.nix;
      description = ''
        Extra initrd firmware paths needed when the cellular kernel/DTS
        (built-in IPA driver) and a firmware archive containing ipa_fws are
        used.  Append these to `hardware.pagani.initrdFirmwarePaths` in the
        host once the cellular firmware archive is supplied; they are not
        applied by default because the current stock archive lacks them.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    # Phosh's layout manager reads display cutouts from gmobile's built-in
    # gresource.  Add the pagani panel entry so the top bar avoids the
    # centre punch-hole and rounded corners.
    nixpkgs.overlays = [
      (final: prev: {
        gmobile = prev.gmobile.overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            install -Dm644 ${./gmobile/oneplus-pagani.json} \
              data/devices/display-panels/oneplus,pagani.json
            substituteInPlace data/gmobile.gresources.xml \
              --replace-fail \
              '    <file preprocess="json-stripblanks">devices/display-panels/oneplus,fajita.json</file>' \
              '    <file preprocess="json-stripblanks">devices/display-panels/oneplus,fajita.json</file>
            <file preprocess="json-stripblanks">devices/display-panels/oneplus,pagani.json</file>'
          '';
        });
      })
    ];

    nixpkgs.hostPlatform = lib.mkDefault "aarch64-linux";

    hardware.deviceTree.enable = lib.mkDefault true;
    hardware.deviceTree.name = lib.mkDefault "qcom/sm8750-oneplus-pagani.dtb";

    # domain_ss3 deep suspend cannot be woken by RTC or the power button on
    # pagani, so default to s2idle.
    boot.kernelParams = [ "mem_sleep_default=s2idle" ];

    # The pagani kernel has no generic SATA/AHCI/NVMe drivers; do not pull the
    # generic desktop module defaults into initrd.
    boot.initrd.includeDefaultModules = lib.mkDefault false;
    boot.initrd.allowMissingModules = lib.mkDefault true;

    boot.kernelPackages = lib.mkDefault (
      pkgs.linuxPackagesFor (
        if cfg.kernelPackage != null then cfg.kernelPackage else pkgs.callPackage ./kernel.nix { }
      )
    );

    hardware.firmware = lib.mkAfter cfg.firmwarePackages;

    # Keep the wireless regulatory database available even when a host does
    # not enable NetworkManager's implicit default.
    hardware.wirelessRegulatoryDatabase = lib.mkDefault true;

    boot.initrd.extraFirmwarePaths = lib.mkIf (cfg.firmwarePackages != [ ]) cfg.initrdFirmwarePaths;
  };
}
