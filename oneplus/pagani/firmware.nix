{ pkgs }:

let
  # Stock 2.400 ADSP + WCN7860/ath12k + Adreno 830 GPU + Brahma Bluetooth +
  # IPA/modem/modem_pr firmware, extracted outside git. Add the verified local
  # archive to the Nix store before evaluating:
  #   nix-store --add-fixed sha256 /path/to/pagani-firmware-2.400-bt-cellular-20261230.tar.zst
  # (sha256 flat: f72cb1e7227bda00aedb5cbcd240d6f01dadb4ea2e0a21c1f82c8a7168daef9e)
  firmwareArchive = pkgs.requireFile {
    name = "pagani-firmware-2.400-bt-cellular-20261230.tar.zst";
    sha256 = "17pgv9l732icz30j22ifxasas7ghsr0d5g2wvfp01nkv4bkv2b7p";
    message = ''
      Missing local OnePlus 13T (pagani) stock 2.400 BT/cellular firmware archive.
      Add the verified tarball to the Nix store with:
        nix-store --add-fixed sha256 /path/to/pagani-firmware-2.400-bt-cellular-20261230.tar.zst
    '';
  };
in
pkgs.runCommand "pagani-firmware-2.400-stock"
  {
    nativeBuildInputs = [
      pkgs.gnutar
      pkgs.zstd
    ];
  }
  ''
    mkdir -p $out/lib/firmware
    tar --zstd -xf ${firmwareArchive} -C $out/lib/firmware
  ''
