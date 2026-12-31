{
  lib,
  pkgs,
  source,
  topologyLine ? "sd1",
}:

let
  sdLineArg = if topologyLine == "sd0" then "-D SPEAKER_SD_LINE=SD_LINE_IDX_I2S_SD0 " else "";

  topology = pkgs.stdenvNoCC.mkDerivation {
    pname = "pagani-audio-topology";
    version = "unstable-20261229";

    src = source;
    nativeBuildInputs = [
      pkgs.gnum4
      pkgs.alsa-utils
    ];

    buildPhase = ''
      runHook preBuild
      m4 ${sdLineArg}-I services/audio/topology \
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
    ucm
    patched-ucm
    wireplumber
    ;
}
