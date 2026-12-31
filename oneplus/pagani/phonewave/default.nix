{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.hardware.pagani.phonewave;
  audioCfg = cfg.audio;

  phonewaveAudio = import ./audio.nix {
    inherit lib pkgs;
    source = cfg.source;
  };

  fastrpcAudio = import ./fastrpc.nix {
    inherit lib pkgs;
    source = cfg.source;
  };

  alsaEnv = {
    ALSA_CONFIG_UCM2 = "${phonewaveAudio.patched-ucm}/share/alsa/ucm2";
  };
in
{
  imports = [ ./cellular.nix ];

  options.hardware.pagani.phonewave = {
    source = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = ''
        Phonewave source tree carrying `devices/pagani/` and the shared
        `services/audio/`, `services/dsp/`, `services/modem/` files.  The
        pagani flake module supplies its pinned input; firmware and private
        inputs are never part of the Phonewave source tree.
      '';
    };

    audio.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Install the offline OnePlus 13T AudioReach topology, ALSA UCM2
        files, WirePlumber card rules, and the open-source Qualcomm FastRPC
        ADSP audio listener (`adsprpcd audiopd`) with its read-only stock
        DSP partition mount service.  This is opt-in and has not been
        verified on hardware yet.
      '';
    };

    cellular = {
      enable = lib.mkEnableOption "pagani cellular modem services";

      probe.enable = lib.mkEnableOption "cellular bring-up diagnostics (qmi-tools, libqmi, ModemManager)";
    };
  };

  config = lib.mkMerge [
    {
      assertions = lib.mkIf audioCfg.enable [
        {
          assertion = cfg.source != null;
          message = ''
            hardware.pagani.phonewave.audio.enable requires
            hardware.pagani.phonewave.source to point at a Phonewave source
            tree containing devices/pagani/ and services/audio/ + services/dsp/.
          '';
        }
      ];
    }

    (lib.mkIf (audioCfg.enable && cfg.source != null) {
      # The topology and UCM files are stage-2 userspace data, not initrd
      # firmware.  The WCD939x/SoundWire/LPASS drivers load after rootfs.
      hardware.firmware = [ phonewaveAudio.topology ];

      environment.variables = alsaEnv;
      # GlobalEnvironment is intentionally avoided (it leaks into every
      # service); set the UCM path on the audio daemons that need it.
      systemd.services = lib.genAttrs [ "pipewire" "wireplumber" "pulseaudio" ] (_: {
        environment = alsaEnv;
      });
      systemd.user.services = lib.genAttrs [ "pipewire" "wireplumber" "pulseaudio" ] (_: {
        environment = alsaEnv;
      });

      services.pipewire.wireplumber.configPackages = [ phonewaveAudio.wireplumber ];
    })

    (lib.mkIf (audioCfg.enable && cfg.source != null) {
      systemd.packages = [ fastrpcAudio ];
      systemd.services.adsprpcd_audiopd.wantedBy = [ "multi-user.target" ];
      systemd.services.fastrpc-dsp-partition.path = [
        pkgs.coreutils
        pkgs.util-linux
      ];
      services.udev.packages = [ fastrpcAudio ];
      users.groups.fastrpc = { };
      environment.systemPackages = [ fastrpcAudio ];
    })
  ];
}
