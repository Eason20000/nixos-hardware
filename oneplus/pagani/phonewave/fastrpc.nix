{
  lib,
  pkgs,
  source,
}:

pkgs.stdenv.mkDerivation rec {
  pname = "fastrpc-audio";
  version = "1.0.9";

  src = pkgs.fetchurl {
    url = "https://github.com/qualcomm/fastrpc/archive/refs/tags/v${version}.tar.gz";
    hash = "sha256-En9ymp/TTLzcwlSpNwJELr4wnoJre+aL4sG6bv3hE6E=";
  };

  sourceRoot = "fastrpc-${version}";

  nativeBuildInputs = [
    pkgs.autoreconfHook
    pkgs.libtool
    pkgs.pkg-config
  ];
  buildInputs = [
    pkgs.libbsd
    pkgs.libmd
    pkgs.libyaml
  ];

  configureFlags = [
    "--sbindir=${placeholder "out"}/bin"
    "--with-config-base-dir=${placeholder "out"}/share/qcom"
    "--with-systemdsystemunitdir=${placeholder "out"}/lib/systemd/system"
    "--with-udevrulesdir=${placeholder "out"}/lib/udev/rules.d"
    "--with-sysusersdir=${placeholder "out"}/lib/sysusers.d"
  ];

  enableParallelBuilding = true;

  postInstall = ''
        # Keep only the ADSP audio listener and its libraries.  The CDSP/SDSP
        # daemons and the upstream 60-fastrpc.rules (which auto-starts rootpd
        # adsprpcd) are outside this package's scope.
        find "$out/bin" -mindepth 1 ! -name adsprpcd -delete
        find "$out/lib" -maxdepth 1 -name 'lib*.so*' \
          ! -name 'libadsprpc*' ! -name 'libadsp_default_listener*' -delete
        filter_out_lib_dirs=(
          "$out/lib/fastrpc_test" "$out/share/fastrpc_test" "$out/include"
          "$out/share/man/man1" "$out/share/man/man3"
        )
        rm -rf "''${filter_out_lib_dirs[@]}"
        find "$out/lib/systemd/system" -type f ! -name adsprpcd_audiopd.service -delete
        rm -f "$out/lib/udev/rules.d/60-fastrpc.rules"
        rm -f "$out/lib/sysusers.d/fastrpc.conf"
        rm -f "$out/share/man/man8"/{cdsprpcd,gdsprpcd,sdsprpcd}.8
        find "$out" -name '*.la' -delete

        install -Dm644 \
          ${source}/services/dsp/fastrpc/audio-libraries.conf \
          "$out/lib/systemd/system/adsprpcd_audiopd.service.d/audio-libraries.conf"
        install -Dm755 \
          ${source}/services/dsp/fastrpc/dsp-partition \
          "$out/lib/fastrpc-phonewave/dsp-partition"
        install -Dm644 \
          ${source}/services/dsp/fastrpc/fastrpc-dsp-partition.service \
          "$out/lib/systemd/system/fastrpc-dsp-partition.service"
        substituteInPlace \
          "$out/lib/systemd/system/fastrpc-dsp-partition.service" \
          --replace-fail "/usr/lib/fastrpc-phonewave/dsp-partition" \
            "$out/lib/fastrpc-phonewave/dsp-partition"

        # fastrpc's compiled config base is under this package; expose the
        # stock dsp partition mount at the path the library expects.
        install -d "$out/share/qcom/phonewave"
        ln -s /run/dsp "$out/share/qcom/phonewave/dsp"

        install -Dm644 LICENSE.txt "$out/share/licenses/fastrpc-audio/LICENSE"

        # ADSP-only udev rule: start the audio listener when either ADSP FastRPC
        # node appears, without pulling in rootpd adsprpcd (hexagonrpcd owns the
        # sensor domain on these phones).
        install -d "$out/lib/udev/rules.d"
        cat > "$out/lib/udev/rules.d/61-fastrpc-adsp-audio.rules" <<'EOF'
    ACTION=="add|change", SUBSYSTEM=="dma_heap", KERNEL=="system", RUN+="${pkgs.acl}/bin/setfacl -m g:fastrpc:rw $env{DEVNAME}"
    ACTION=="add|change", SUBSYSTEM=="misc", KERNEL=="fastrpc-adsp", OWNER="root", GROUP="fastrpc", MODE="0640", TAG+="systemd", ENV{SYSTEMD_WANTS}+="adsprpcd_audiopd.service"
    ACTION=="add|change", SUBSYSTEM=="misc", KERNEL=="fastrpc-adsp-secure", TAG+="systemd", ENV{SYSTEMD_WANTS}+="adsprpcd_audiopd.service"
    EOF
  '';

  postFixup = ''
    patchelf --set-rpath "$out/lib:${lib.makeLibraryPath [ pkgs.glibc ]}" \
      "$out/bin/adsprpcd"
  '';

  meta = {
    description = "Qualcomm FastRPC ADSP audio listener (Phonewave Nix packaging)";
    homepage = "https://github.com/qualcomm/fastrpc";
    license = lib.licenses.bsd3;
    platforms = lib.platforms.linux;
    mainProgram = "adsprpcd";
  };
}
