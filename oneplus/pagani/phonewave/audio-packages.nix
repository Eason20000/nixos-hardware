{
  lib,
  pkgs,
  source,
  acdb,
  topologyLine ? "sd1",
}:

let
  sdLineArg = if topologyLine == "sd0" then "-D SPEAKER_SD_LINE=SD_LINE_IDX_I2S_SD0 " else "";

  topology = pkgs.stdenvNoCC.mkDerivation {
    pname = "pagani-audio-topology";
    version = "unstable-20261231";

    src = source;
    nativeBuildInputs = [
      pkgs.gnum4
      pkgs.alsa-utils
      pkgs.python3
    ];

    buildPhase = ''
      runHook preBuild
      python3 services/audio/voicegen/acdbcal.py ${acdb} TFADSP_RX_CFG \
        0xB0000002 0x4079 0xEF000000=0 > acdb-cal.m4
      python3 services/audio/voicegen/acdbcal.py ${acdb} TFADSP_POST_CFG \
        0xB0000002 0x4418 0xEF000000=0 >> acdb-cal.m4
      python3 services/audio/voicegen/acdbcal.py ${acdb} TFADSP_TX_CFG \
        0xB00000D5 0x444C >> acdb-cal.m4
      python3 services/audio/voicegen/acdbcal.py ${acdb} TFADSP_SENSE_CFG \
        0xB00000D5 0x431D >> acdb-cal.m4
      python3 services/audio/voicegen/acdbcal.py ${acdb} TFADSP_SAL_CFG \
        0xB0000002 0x4012 --omit=0x08001016 >> acdb-cal.m4
      test "$(grep -c '^define' acdb-cal.m4)" -eq 5
      m4 ${sdLineArg}-I services/audio/topology acdb-cal.m4 \
        devices/pagani/audio/topology/OnePlus-Pagani.m4 \
        > OnePlus-Pagani-tplg.conf
      alsatplg -c OnePlus-Pagani-tplg.conf -o OnePlus-Pagani-tplg.bin
      test -s OnePlus-Pagani-tplg.bin
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      install -Dm644 OnePlus-Pagani-tplg.bin \
        "$out/lib/firmware/qcom/sm8750/OnePlus-Pagani-tplg.bin"
      runHook postInstall
    '';

    meta = {
      description = "OnePlus 13T (pagani) AudioReach topology";
      license = lib.licenses.bsd3;
      platforms = lib.platforms.all;
    };
  };

  ucm = pkgs.stdenvNoCC.mkDerivation {
    pname = "pagani-audio-ucm2";
    version = "unstable-20261229";

    src = source;
    dontBuild = true;

    installPhase = ''
      runHook preInstall
      install -Dm644 \
        services/audio/ucm/ucm2/Qualcomm/sm8750/OnePlus-Pagani/HiFi.conf \
        "$out/share/alsa/ucm2/Qualcomm/sm8750/OnePlus-Pagani/HiFi.conf"
      install -Dm644 \
        services/audio/ucm/ucm2/conf.d/sm8750/OnePlus-Pagani.conf \
        "$out/share/alsa/ucm2/conf.d/sm8750/OnePlus-Pagani.conf"
      install -Dm644 \
        services/audio/ucm/ucm2/conf.d/sm8750/OnePlus-Pagani.conf \
        "$out/share/alsa/ucm2/conf.d/sm8750/OnePlus-13s-pagani-24875.conf"
      runHook postInstall
    '';

    meta = {
      description = "OnePlus 13T (pagani) ALSA UCM2 configuration";
      license = lib.licenses.mit;
      platforms = lib.platforms.all;
    };
  };

  patched-ucm = pkgs.buildEnv {
    name = "alsa-ucm2-pagani";
    paths = [
      pkgs.alsa-ucm-conf
      ucm
    ];
    pathsToLink = [ "/share/alsa/ucm2" ];
  };

  tfadspCalibration = pkgs.stdenv.mkDerivation {
    pname = "pagani-tfadsp-calibration";
    version = "unstable-20261231";

    src = source;
    buildInputs = [ pkgs.alsa-lib ];

    buildPhase = ''
      runHook preBuild
      make -C services/audio/tfadsp-calibration
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      install -Dm755 services/audio/tfadsp-calibration/tfadsp-calibration \
        "$out/bin/tfadsp-calibration"
      install -Dm644 services/audio/tfadsp-calibration/LICENSE \
        "$out/share/licenses/tfadsp-calibration/LICENSE"
      runHook postInstall
    '';

    meta = {
      description = "OnePlus 13T (pagani) factory speaker resistance calibration for TFA DSP";
      license = lib.licenses.mit;
      platforms = lib.platforms.linux;
    };
  };

  wireplumber = pkgs.stdenvNoCC.mkDerivation {
    pname = "pagani-audio-wireplumber";
    version = "unstable-20261229";

    src = source;
    dontBuild = true;

    installPhase = ''
      runHook preInstall
      install -Dm644 \
        image/rootfs/usr/share/wireplumber/wireplumber.conf.d/51-phone-audio.conf \
        "$out/share/wireplumber/wireplumber.conf.d/51-phone-audio.conf"
      runHook postInstall
    '';

    meta = {
      description = "OnePlus 13T (pagani) WirePlumber sound card rules";
      license = lib.licenses.mit;
      platforms = lib.platforms.all;
    };
  };
in
{
  inherit
    topology
    tfadspCalibration
    ucm
    patched-ucm
    wireplumber
    ;
}
