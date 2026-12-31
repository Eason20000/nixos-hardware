{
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
