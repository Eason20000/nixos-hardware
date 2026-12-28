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
    topologyLine = audioCfg.topologyLine;
  };

  fastrpcAudio = import ./fastrpc.nix {
    inherit lib pkgs;
    source = cfg.source;
  };

  wantsSource = cfg.source != null && (audioCfg.enable || audioCfg.adsprpcd.enable);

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
        `services/audio/` topology/UCM/WirePlumber files.  Supplied by the
        host (for example a pinned flake input); firmware and private inputs
        are never part of the Phonewave source tree.
      '';
    };

    audio = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = ''
          Install the offline OnePlus 13T AudioReach topology, ALSA UCM2
          files and WirePlumber card rules.  This is opt-in and has not been
          verified on hardware yet.
        '';
      };

      topologyLine = lib.mkOption {
        type = lib.types.enum [
          "sd1"
          "sd0"
        ];
        default = "sd1";
        description = ''
          Secondary MI2S data line used by the speaker topology.  SD1 is the
          default; SD0 is the alternative inferred variant pending hardware
          confirmation.
        '';
      };

      wireplumber.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = ''
          Add the Phonewave WirePlumber rules for the OnePlus-Pagani sound
          card to `services.pipewire.wireplumber.configPackages`.
        '';
      };

      adsprpcd.enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = ''
          Build and install the open-source Qualcomm FastRPC ADSP audio
          listener (`adsprpcd audiopd`), its udev rule, the FastRPC group, and
          the read-only stock DSP partition mount service.  Independent of the
          topology/UCM switch so the role of audiopd can be tested separately.
        '';
      };
    };
  };

  config = lib.mkMerge [
    {
      assertions = lib.mkIf (audioCfg.enable || audioCfg.adsprpcd.enable) [
        {
          assertion = cfg.source != null;
          message = ''
            hardware.pagani.phonewave.audio features require
            hardware.pagani.phonewave.source to point at a Phonewave source
            tree containing devices/pagani/ and services/audio/ + services/dsp/.
          '';
        }
      ];
    }

    (lib.mkIf (audioCfg.enable && wantsSource) {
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
    })

    (lib.mkIf (audioCfg.enable && wantsSource && audioCfg.wireplumber.enable) {
      services.pipewire.wireplumber.configPackages = [ phonewaveAudio.wireplumber ];
    })

    (lib.mkIf (audioCfg.adsprpcd.enable && wantsSource) {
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
