{ pkgs }:

let
  # Stock 2.400 odm/etc/acdbdata/acdb_cal.acdb, used at build time by
  # acdbcal.py for the speaker protection topology calibrations.
  acdb = pkgs.requireFile {
    name = "acdb_cal.acdb";
    sha256 = "1dl5d8gndm6yjs7mx4ll77m33vya43n4660i72wbi4wlssg5pss2";
    message = ''
      Missing local OnePlus 13T (pagani) stock audio calibration database.
      Add the verified file to the Nix store with:
        nix-store --add-fixed sha256 /path/to/odm/etc/acdbdata/acdb_cal.acdb
    '';
  };

  tfadspRx = pkgs.requireFile {
    name = "libtfadsp_sb5_5_rx.so";
    sha256 = "0igcqry23h5fhz9k3h78lw39b18r29vx8bakgm9ly7jv2fq5mz9j";
    message = ''
      Missing local OnePlus 13T (pagani) stock TFA speaker protection library.
      Add the verified file to the Nix store with:
        nix-store --add-fixed sha256 /path/to/odm/lib/rfsa/adsp/libtfadsp_sb5_5_rx.so
    '';
  };

  tfadspTx = pkgs.requireFile {
    name = "libtfadsp_sb5_5_tx.so";
    sha256 = "131r768bg09aix27j2y8cyp32xpxcwr1nni69l4rbpr2wgv22788";
    message = ''
      Missing local OnePlus 13T (pagani) stock TFA sense library.
      Add the verified file to the Nix store with:
        nix-store --add-fixed sha256 /path/to/odm/lib/rfsa/adsp/libtfadsp_sb5_5_tx.so
    '';
  };

  tfadspNlc = pkgs.requireFile {
    name = "nlc_bgth_v1_5.so";
    sha256 = "0h3mx1scp72vg5ix39wa5797m7y4b6hmfxkk9h1871z4v3lxj4fg";
    message = ''
      Missing local OnePlus 13T (pagani) stock OPLUS speaker post-processing library.
      Add the verified file to the Nix store with:
        nix-store --add-fixed sha256 /path/to/odm/lib/rfsa/adsp/nlc_bgth_v1_5.so
    '';
  };

  # The ADSP audio domain looks for its modules in ADSP_LIBRARY_PATH.
  tfadspLibs = pkgs.runCommand "pagani-tfadsp-libs" { } ''
    install -Dm644 ${tfadspRx} "$out/lib/dsp/adsp/libtfadsp_sb5_5_rx.so"
    install -Dm644 ${tfadspTx} "$out/lib/dsp/adsp/libtfadsp_sb5_5_tx.so"
    install -Dm644 ${tfadspNlc} "$out/lib/dsp/adsp/nlc_bgth_v1_5.so"
  '';
in
{
  inherit
    acdb
    tfadspLibs
    ;
}
