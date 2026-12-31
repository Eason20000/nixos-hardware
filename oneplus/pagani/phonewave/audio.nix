{
  config,
  lib,
  pkgs,
  ...
}:

let
  source = import ./source.nix { inherit pkgs; };
  audioData = import ../audio-data.nix { inherit pkgs; };
  phonewaveAudio = import ./audio-packages.nix {
    inherit lib pkgs source;
    acdb = audioData.acdb;
  };
  kernelRelease = config.boot.kernelPackages.kernel.modDirVersion;
  # The calibration program reads its conf from
  # /usr/lib/modules/<release>/ and the card/serial files under a --root;
  # this root carries the pagani conf and symlinks those live paths.
  tfadspConfRoot = pkgs.runCommand "pagani-tfadsp-conf-root" { } ''
    install -Dm644 ${source}/devices/pagani/boot/tail/tfadsp-calibration.conf \
      "$out/usr/lib/modules/${kernelRelease}/tfadsp-calibration.conf"
    mkdir -p "$out/proc" "$out/run"
    ln -s /proc/asound "$out/proc/asound"
    ln -s /run/pagani-persist "$out/run/pagani-persist"
  '';
  persistMountScript = pkgs.writeShellScript "pagani-persist-tfadsp-mount" ''
    set -eu
    d=/run/pagani-persist
    mountpoint -q "$d" && exit 0
    if mount -t ext4 -o ro,noload,nodev,nosuid,noexec \
        /dev/disk/by-partlabel/persist "$d" 2>/dev/null; then
      exit 0
    fi
    rw=$(findmnt -n -o TARGET --source /dev/disk/by-partlabel/persist | head -n 1)
    [ -n "$rw" ] && mount --bind -o ro "$rw" "$d"
  '';
  calibrationScript = pkgs.writeShellScript "pagani-tfadsp-calibration-run" ''
    # Stock falls back to the topology's nominal resistance when the
    # factory file is absent (as on this phone), so that is not a failure.
    if [ ! -f /run/pagani-persist/media/tfa_cali.bin ]; then
      echo "no factory tfa_cali.bin on persist: the topology's Re25 stays"
      exit 0
    fi
    for _ in $(seq 1 30); do
      [ -e /proc/asound/card0/id ] && break
      sleep 1
    done
    rc=0
    for n in 0 1 2 3; do
      ${phonewaveAudio.tfadspCalibration}/bin/tfadsp-calibration \
        --root ${tfadspConfRoot} controlC$n || rc=1
    done
    exit $rc
  '';
  fastrpcAudio = import ./fastrpc.nix {
    inherit lib pkgs source;
  };
  alsaEnv = {
    ALSA_CONFIG_UCM2 = "${phonewaveAudio.patched-ucm}/share/alsa/ucm2";
  };
in
{
  # The topology and UCM files are stage-2 userspace data, not initrd firmware.
  hardware.firmware = [ phonewaveAudio.topology ];

  environment.variables = alsaEnv;
  # GlobalEnvironment is intentionally avoided (it leaks into every service);
  # set the UCM path on the audio daemons that need it.
  systemd.services = lib.genAttrs [ "pipewire" "wireplumber" "pulseaudio" ] (_: {
    environment = alsaEnv;
  }) // {
    adsprpcd_audiopd = {
      wantedBy = [ "multi-user.target" ];
      environment.ADSP_LIBRARY_PATH = "${audioData.tfadspLibs}/lib/dsp/adsp;/run/dsp/adsp";
    };
    fastrpc-dsp-partition.path = [
      pkgs.coreutils
      pkgs.util-linux
    ];
    pagani-persist-tfadsp = {
      description = "Mount pagani persist read-only for TFADSP calibration";
      wantedBy = [ "multi-user.target" ];
      before = [ "pagani-tfadsp-calibration.service" ];
      path = [
        pkgs.coreutils
        pkgs.util-linux
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        RuntimeDirectory = "pagani-persist";
        RuntimeDirectoryMode = "0755";
        ExecStart = "${persistMountScript}";
      };
    };
    pagani-tfadsp-calibration = {
      description = "Set the TFA DSP speaker factory resistance on pagani";
      wantedBy = [ "multi-user.target" ];
      requires = [ "pagani-persist-tfadsp.service" ];
      after = [
        "pagani-persist-tfadsp.service"
        "systemd-udevd.service"
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${calibrationScript}";
      };
    };
  };
  systemd.user.services = lib.genAttrs [ "pipewire" "wireplumber" "pulseaudio" ] (_: {
    environment = alsaEnv;
  });

  services.pipewire.wireplumber.configPackages = [ phonewaveAudio.wireplumber ];

  systemd.packages = [ fastrpcAudio ];
  services.udev.packages = [ fastrpcAudio ];
  users.groups.fastrpc = { };
  environment.systemPackages = [ fastrpcAudio ];
}
