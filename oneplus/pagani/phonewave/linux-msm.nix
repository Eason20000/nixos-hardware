{
  lib,
  pkgs,
  source,
}:

let
  qrtr = pkgs.stdenv.mkDerivation {
    pname = "qrtr";
    version = "2026.10.27";

    src = pkgs.fetchurl {
      url = "https://github.com/linux-msm/qrtr/archive/29e36ae164389580a0f8ea7a7fdb728140ae978d.tar.gz";
      hash = "sha256-ZvhGxEegoDAufdm1RQw4lFCBEAsEaXu56zmZTEXdrk4=";
    };
    sourceRoot = "qrtr-29e36ae164389580a0f8ea7a7fdb728140ae978d";

    buildPhase = ''
      runHook preBuild
      $CC -O2 -shared -fPIC -Iinclude -Wl,-soname,libqrtr.so.1 \
        lib/logging.c lib/qmi.c lib/qrtr.c -o libqrtr.so.1.2
      ln -s libqrtr.so.1.2 libqrtr.so.1
      ln -s libqrtr.so.1 libqrtr.so
      $CC -O2 -Iinclude src/addr.c src/cfg.c -L. -lqrtr \
        -Wl,-rpath,"$out/lib" -o qrtr-cfg
      $CC -O2 -Iinclude src/lookup.c -L. -lqrtr \
        -Wl,-rpath,"$out/lib" -o qrtr-lookup
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      install -Dm755 libqrtr.so.1.2 "$out/lib/libqrtr.so.1.2"
      ln -s libqrtr.so.1.2 "$out/lib/libqrtr.so.1"
      ln -s libqrtr.so.1 "$out/lib/libqrtr.so"
      install -Dm644 include/libqrtr.h "$out/include/libqrtr.h"
      install -Dm755 qrtr-cfg qrtr-lookup -t "$out/bin"
      install -Dm644 LICENSE "$out/share/licenses/qrtr/LICENSE"
      runHook postInstall
    '';

    meta = {
      description = "Qualcomm IPC Router library and tools";
      homepage = "https://github.com/linux-msm/qrtr";
      license = lib.licenses.bsd3;
      platforms = lib.platforms.linux;
    };
  };

  rmtfs = pkgs.stdenv.mkDerivation {
    pname = "rmtfs";
    version = "2026.10.27";

    src = pkgs.fetchurl {
      url = "https://github.com/linux-msm/rmtfs/archive/b30a3eb38f9af283f18dbd3c7755653efc52c094.tar.gz";
      hash = "sha256-BY2lHKxIskfA50lMAuQzCRasy8ktopdXtUei+veMSyc=";
    };
    sourceRoot = "rmtfs-b30a3eb38f9af283f18dbd3c7755653efc52c094";

    patches = [ "${source}/services/modem/linux-msm/rmtfs-oneplus-nv-backup.patch" ];

    buildInputs = [
      pkgs.udev
      qrtr
    ];

    buildPhase = ''
      runHook preBuild
      $CC -O2 -Wall -I${qrtr}/include \
        qmi_rmtfs.c rmtfs.c rproc.c sharedmem.c storage.c util.c \
        -L${qrtr}/lib -lqrtr -ludev -lpthread -o rmtfs
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      install -Dm755 rmtfs -t "$out/bin"
      install -Dm644 LICENSE "$out/share/licenses/rmtfs/LICENSE"
      runHook postInstall
    '';

    meta = {
      description = "Qualcomm modem file system service over QRTR";
      homepage = "https://github.com/linux-msm/rmtfs";
      license = lib.licenses.bsd3;
      platforms = lib.platforms.linux;
    };
  };

  tqftpserv = pkgs.stdenv.mkDerivation {
    pname = "tqftpserv";
    version = "2026.10.27";

    src = pkgs.fetchurl {
      url = "https://github.com/linux-msm/tqftpserv/archive/eb4b9a04ff92d2753ededf32cc3b6ed287f6e29b.tar.gz";
      hash = "sha256-qHOa0cjI0Vntj4P8OyACDSIlVzQ6Y04DCPxTX4Dcqvc=";
    };
    sourceRoot = "tqftpserv-eb4b9a04ff92d2753ededf32cc3b6ed287f6e29b";

    patches = [
      "${source}/services/modem/linux-msm/tqftpserv-carrier-configuration.patch"
      "${source}/services/modem/linux-msm/tqftpserv-modem-configuration.patch"
    ];

    buildInputs = [
      pkgs.xz
      pkgs.zstd
      qrtr
    ];

    buildPhase = ''
      runHook preBuild
      $CC -O2 -Wall -DHAVE_XZ -DHAVE_ZSTD -I${qrtr}/include \
        translate.c tqftpserv.c xz-decompress.c zstd-decompress.c \
        -L${qrtr}/lib -lqrtr -llzma -lzstd -o tqftpserv
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      install -Dm755 tqftpserv -t "$out/bin"
      install -Dm644 LICENSE "$out/share/licenses/tqftpserv/LICENSE"
      runHook postInstall
    '';

    meta = {
      description = "Qualcomm modem TFTP file server over QRTR";
      homepage = "https://github.com/linux-msm/tqftpserv";
      license = lib.licenses.bsd3;
      platforms = lib.platforms.linux;
    };
  };

  qmi-tools = pkgs.stdenv.mkDerivation {
    pname = "qmi-tools";
    version = "unstable-20261229";

    src = "${source}/services/modem/qmi-tools";
    buildInputs = [ qrtr ];

    buildPhase = ''
      runHook preBuild
      for tool in qmi-ids qmi-nas-reject qmi-online qmi-provision qmi-status qmi-verify-pin; do
        $CC -O2 -Wall -I${qrtr}/include "$tool.c" -L${qrtr}/lib -lqrtr -o "$tool"
      done
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      for tool in qmi-ids qmi-nas-reject qmi-online qmi-provision qmi-status qmi-verify-pin; do
        install -Dm755 "$tool" -t "$out/bin"
      done
      runHook postInstall
    '';

    meta = {
      description = "Small QMI clients for Phonewave cellular bring-up";
      license = lib.licenses.mit;
      platforms = lib.platforms.linux;
    };
  };
in
{
  inherit
    qrtr
    rmtfs
    tqftpserv
    qmi-tools
    ;
}
