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

  # Stock odm/firmware/tfa98xx.cnt (5699 bytes) with the TFA9873 board
  # settings for the two speakers. Blob stays outside git; add it with:
  #   nix-store --add-fixed sha256 /path/to/odm/firmware/tfa98xx.cnt
  # (sha256 flat: 8574cf32ad2f21d7f036b2cd349f03b626187e78d55e52f49bb7ccd2ec770a4e)
  tfaContainerFile = pkgs.requireFile {
    name = "tfa98xx.cnt";
    sha256 = "0khafznd5k5pkgs54pnmg1z1h9mn0fgk9kdj6vqdf89gmlrcyx45";
    message = ''
      Missing local OnePlus 13T (pagani) stock TFA98xx container.
      Add the verified file to the Nix store with:
        nix-store --add-fixed sha256 /path/to/odm/firmware/tfa98xx.cnt
    '';
  };

  stockFirmware = pkgs.runCommand "pagani-firmware-2.400-stock"
    {
      nativeBuildInputs = [
        pkgs.gnutar
        pkgs.zstd
      ];
    }
    ''
      mkdir -p $out/lib/firmware
      tar --zstd -xf ${firmwareArchive} -C $out/lib/firmware
    '';

  tfaContainer = pkgs.runCommand "pagani-tfa98xx-container" { } ''
    install -Dm644 ${tfaContainerFile} $out/lib/firmware/tfa98xx.cnt
  '';
in
[
  stockFirmware
  tfaContainer
]
