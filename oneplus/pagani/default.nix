{
  lib,
  pkgs,
  ...
}:

let
  # Linux Perpetua is configured for clang/LLVM and needs a case-sensitive,
  # permission-preserving builder filesystem.  Cross-build only the kernel
  # package on x86_64 builders; the rest of the closure stays aarch64.
  crossPkgs = import pkgs.path {
    localSystem = "x86_64-linux";
    crossSystem = pkgs.stdenv.hostPlatform.system;
  };

  kernelPackage = crossPkgs.callPackage ./kernel.nix { };
  firmwarePackage = import ./firmware.nix { inherit pkgs; };
in
{
  imports = [ ./phonewave ];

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

  boot.kernelPackages = lib.mkDefault (pkgs.linuxPackagesFor kernelPackage);

  hardware.firmware = [ firmwarePackage ];

  # Keep the wireless regulatory database available even when a host does
  # not enable NetworkManager's implicit default.
  hardware.wirelessRegulatoryDatabase = lib.mkDefault true;

  boot.initrd.extraFirmwarePaths = import ./initrd-firmware-paths.nix;
}
