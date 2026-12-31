{
  config,
  lib,
  pkgs,
  ...
}:

let
  source = import ./source.nix { inherit pkgs; };
  sensorsSrcs = "${source}/services/sensors";

  hexagonrpcd = pkgs.stdenv.mkDerivation (finalAttrs: {
    pname = "hexagonrpcd";
    version = "0.5.0";

    src = pkgs.fetchurl {
      url = "https://github.com/linux-msm/hexagonrpc/archive/da7a3742ab8d5273a281b70ee11f16fb2cb6a690.tar.gz";
      hash = "sha256-ZRq1Pc+SonZrpuxCysLM29ZzgtpSEbFMX6M7YYFTxDU=";
    };
    sourceRoot = "hexagonrpc-da7a3742ab8d5273a281b70ee11f16fb2cb6a690";

    patches = [
      "${sensorsSrcs}/hexagonrpcd/0001-rpcd-Serve-the-sensor-configuration-from-odm-too.patch"
      "${sensorsSrcs}/hexagonrpcd/0002-rpcd-Serve-odm-etc-sensor-config-too.patch"
      "${sensorsSrcs}/hexagonrpcd/0003-rpcd-Open-the-non-secure-node-when-the-secure-one-is-missing.patch"
      "${sensorsSrcs}/hexagonrpcd/0004-rpcd-Answer-a-call-it-cannot-take-with-its-error.patch"
      "${sensorsSrcs}/hexagonrpcd/0005-hexagonfs-refuse-fd-numbers-that-alias-an-assigned-descriptor.patch"
      "${sensorsSrcs}/hexagonrpcd/0006-apps_std-hand-back-defined-handles-never-close-the-root-fd.patch"
      "${sensorsSrcs}/hexagonrpcd/0007-hexagonrpcd-serve-factory_data-to-the-sensor-PD.patch"
    ];

    nativeBuildInputs = [
      pkgs.meson
      pkgs.ninja
      pkgs.pkg-config
    ];
    buildInputs = [
      pkgs.json-c
    ];

    mesonFlags = [
      "--prefix=${placeholder "out"}"
      "--libexecdir=lib"
      "--buildtype=release"
    ];

    buildPhase = ''
      runHook preBuild
      meson compile -C build hexagonrpcd sscregistrygen
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      install -Dm755 build/hexagonrpcd/hexagonrpcd -t "$out/bin"
      install -Dm755 build/libhexagonrpc/libhexagonrpc.so.0.5 "$out/lib/libhexagonrpc.so.0.5"
      ln -s libhexagonrpc.so.0.5 "$out/lib/libhexagonrpc.so.0"
      ln -s libhexagonrpc.so.0.5 "$out/lib/libhexagonrpc.so"
      install -Dm755 ${sensorsSrcs}/hexagonrpcd/stock-sensors "$out/lib/hexagonrpcd/stock-sensors"
      substituteInPlace "$out/lib/hexagonrpcd/stock-sensors" \
        --replace-fail '#!/usr/bin/env python3' "#!${pkgs.python3}/bin/python3"
      install -Dm755 build/tools/sscregistrygen "$out/lib/hexagonrpcd/sscregistrygen"
      install -Dm644 COPYING "$out/share/licenses/hexagonrpcd/COPYING"
      runHook postInstall
    '';

    postFixup = ''
      patchelf --set-rpath "$out/lib:${lib.makeLibraryPath [ pkgs.glibc ]}" \
        "$out/bin/hexagonrpcd" "$out/lib/hexagonrpcd/sscregistrygen"
    '';

    meta = {
      description = "FastRPC server that hands the ADSP sensor drivers their configuration";
      homepage = "https://github.com/linux-msm/hexagonrpc";
      license = lib.licenses.gpl3Plus;
      platforms = lib.platforms.linux;
      mainProgram = "hexagonrpcd";
    };
  });

  steinerd = pkgs.rustPlatform.buildRustPackage {
    pname = "steinerd";
    version = "0.1.0";

    src = "${sensorsSrcs}/steinerd";
    cargoLock.lockFile = "${sensorsSrcs}/steinerd/Cargo.lock";
    doCheck = false;

    postInstall = ''
      install -Dm644 ${sensorsSrcs}/steinerd/packaging/org.steinerd.conf \
        "$out/etc/dbus-1/system.d/org.steinerd.conf"
      install -Dm644 ${sensorsSrcs}/steinerd/packaging/org.steinerd.service \
        "$out/share/dbus-1/system-services/org.steinerd.service"
      substituteInPlace "$out/share/dbus-1/system-services/org.steinerd.service" \
        --replace-fail 'Exec=/usr/bin/steinerd' 'Exec=${placeholder "out"}/bin/steinerd'
      install -Dm644 ${sensorsSrcs}/steinerd/LICENSE "$out/share/licenses/steinerd/LICENSE"
      install -Dm644 ${sensorsSrcs}/steinerd/LICENSE.GPL-3.0 "$out/share/licenses/steinerd/LICENSE.GPL-3.0"
    '';

    meta = {
      description = "Sensor service for phones whose sensors sit behind a DSP";
      license = lib.licenses.mit;
      platforms = lib.platforms.linux;
    };
  };

  # stock-sensors' tail: the socinfo overlay and steinerd top axis from the
  # pagani device data. soc_id/revision come from /sys/devices/soc0 at runtime.
  sensorsTail = pkgs.runCommand "pagani-sensors-tail" { } ''
    install -Dm644 ${source}/devices/pagani/boot/tail/steinerd/top "$out/steinerd/top"
    install -d "$out/hexagonrpcd/socinfo"
    for f in ${source}/devices/pagani/boot/tail/hexagonrpcd/socinfo/*; do
      install -Dm644 "$f" "$out/hexagonrpcd/socinfo/$(basename "$f")"
    done
  '';
in
{
  environment.systemPackages = [
    steinerd
  ];

  services.dbus.packages = [
    steinerd
  ];

  services.udev.extraRules = builtins.readFile "${sensorsSrcs}/hexagonrpcd/70-hexagonrpcd.rules";

  systemd.services = {
    "hexagonrpcd-stock-sensors@adsp" = {
      description = "Copy the ADSP sensor configuration from the stock partitions";
      wants = [ "run-persist.mount" ];
      after = [ "run-persist.mount" ];
      before = [ "hexagonrpcd@adsp.service" ];
      path = [
        pkgs.coreutils
        pkgs.device-mapper
        pkgs.util-linux
      ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${hexagonrpcd}/lib/hexagonrpcd/stock-sensors --dsp adsp /run/hexagonrpcd --tail ${sensorsTail}";
      };
    };

    "hexagonrpcd@adsp" = {
      description = "Sensor configuration for the ADSP (hexagonrpcd)";
      wantedBy = [ "multi-user.target" ];
      requires = [ "hexagonrpcd-stock-sensors@adsp.service" ];
      after = [ "hexagonrpcd-stock-sensors@adsp.service" ];
      restartIfChanged = true;
      serviceConfig = {
        Type = "exec";
        ExecStart = "${hexagonrpcd}/bin/hexagonrpcd -f /dev/fastrpc-adsp-secure -d adsp -s -R /run/hexagonrpcd";
        Restart = "always";
        RestartSec = 1;
        PrivateDevices = true;
        DevicePolicy = "closed";
        DeviceAllow = [
          "/dev/fastrpc-adsp-secure rw"
          "/dev/fastrpc-adsp rw"
        ];
        BindPaths = [
          "-/dev/fastrpc-adsp-secure"
          "-/dev/fastrpc-adsp"
        ];
        ProtectSystem = "strict";
        ProtectHome = true;
        NoNewPrivileges = true;
        ProtectKernelTunables = true;
        ProtectKernelModules = true;
        PrivateTmp = true;
      };
      unitConfig.StartLimitIntervalSec = 0;
    };

    steinerd = {
      description = "Sensor service";
      wantedBy = [ "multi-user.target" ];
      after = [
        "dbus.service"
        "hexagonrpcd@adsp.service"
      ];
      serviceConfig = {
        Type = "dbus";
        BusName = "org.steinerd";
        ExecStart = "${steinerd}/bin/steinerd";
        Restart = "on-failure";
        RestartSec = 2;
        TimeoutStopSec = 5;
        NoNewPrivileges = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        ProtectControlGroups = true;
        ProtectKernelLogs = true;
        CapabilityBoundingSet = [ "~CAP_SYS_MODULE" ];
        SystemCallFilter = [ "~@module" ];
        DevicePolicy = "closed";
        DeviceAllow = [ "char-rpmsg_char rw" ];
        RestrictAddressFamilies = [
          "AF_UNIX"
          "AF_QIPCRTR"
        ];
        RestrictSUIDSGID = true;
        LockPersonality = true;
        UMask = "0077";
        StateDirectory = "steinerd";
      };
    };
  };
}
