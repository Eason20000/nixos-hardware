{
  config,
  lib,
  pkgs,
  ...
}:

let
  phonewave = config.hardware.pagani.phonewave;
  cfg = phonewave.cellular;
  linuxMsm = import ./linux-msm.nix {
    inherit lib pkgs;
    source = phonewave.source;
  };

  efsCopy = pkgs.writeShellScriptBin "pagani-cellular-efs-copy" ''
    set -eu
    export PATH=${lib.makeBinPath [ pkgs.coreutils ]}:$PATH
    dest="''${1:-${cfg.efsDirectory}}"
    stanvbk="''${2:-oplusstanvbk_b}"
    umask 077

    if [ "$(id -u)" != 0 ]; then
      echo "pagani-cellular-efs-copy: run as root" >&2
      exit 1
    fi
    install -d -m 0700 "$dest"

    copy_one() {
      name=$1
      part=$2
      src="/dev/disk/by-partlabel/$part"
      if [ ! -b "$src" ]; then
        echo "pagani-cellular-efs-copy: missing block device $src" >&2
        return 1
      fi
      tmp="$dest/.$name.tmp"
      dd if="$src" of="$tmp" bs=4M status=none
      chmod 0600 "$tmp"
      mv -f "$tmp" "$dest/$name"
      printf '%s  %s\n' "$(sha256sum "$dest/$name" | cut -d' ' -f1)" "$name"
    }

    copy_one modem_fs1 modemst1
    copy_one modem_fs2 modemst2
    copy_one modem_fsc fsc
    copy_one modem_fsg fsg
    copy_one oem_dycnvbk oplusdycnvbk
    copy_one oem_stanvbk "$stanvbk"
  '';

  modemStart = pkgs.writeShellScript "pagani-modem-start" ''
    set -eu

    mss=
    for _ in {1..150}; do
      for p in /sys/class/remoteproc/remoteproc*; do
        if [ -e "$p/name" ] && [ "$(cat "$p/name")" = modem ]; then
          mss=$p
          break
        fi
      done
      [ -n "$mss" ] && break
      sleep 0.2
    done
    if [ -z "$mss" ]; then
      echo "pagani-modem: no modem remoteproc" >&2
      exit 1
    fi

    for _ in {1..50}; do
      if systemctl is-active --quiet rmtfs.service tqftpserv.service; then
        break
      fi
      sleep 0.2
    done
    if ! systemctl is-active --quiet rmtfs.service tqftpserv.service; then
      echo "pagani-modem: rmtfs/tqftpserv are not active" >&2
      exit 1
    fi

    rmtfs_up=0
    for _ in {1..50}; do
      if qrtr-lookup 2>/dev/null | awk '$1 == 14 { found = 1 } END { exit !found }'; then
        rmtfs_up=1
        break
      fi
      sleep 0.2
    done
    if [ "$rmtfs_up" != 1 ]; then
      echo "pagani-modem: rmtfs is not serving on QRTR" >&2
      exit 1
    fi

    # A crash must stay stopped; never write stop/unbind to the MPSS.
    for attr in recovery coredump; do
      if [ -w "$mss/$attr" ]; then
        echo disabled > "$mss/$attr"
      fi
    done

    state=$(cat "$mss/state")
    case "$state" in
      running)
        exit 0
        ;;
      offline)
        echo start > "$mss/state"
        ;;
      *)
        echo "pagani-modem: modem is $state; refusing to touch it" >&2
        exit 1
        ;;
    esac

    for _ in {1..150}; do
      state=$(cat "$mss/state")
      if [ "$state" = running ]; then
        exit 0
      fi
      if [ "$state" = crashed ]; then
        echo "pagani-modem: modem crashed during start" >&2
        exit 1
      fi
      sleep 0.2
    done
    echo "pagani-modem: modem did not reach running (state=$state)" >&2
    exit 1
  '';
in
{
  options.hardware.pagani.phonewave.cellular = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Build and install Phonewave's qrtr, rmtfs, tqftpserv and qmi-tools
        packages, the read-only `pagani-cellular-efs-copy` helper and define
        the pagani cellular services.  Nothing starts
        unless `cellular.modem.enable` or a manual unit start asks for it.
        The rmtfs service only reads a user-supplied EFS copy directory and
        never opens real modem/NV/fsg/persist partitions.
      '';
    };

    efsDirectory = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/pagani-cellular/modem-efs";
      description = ''
        Directory holding the read-only EFS copies named modem_fs1,
        modem_fs2, modem_fsc, modem_fsg, oem_dycnvbk and oem_stanvbk for
        `rmtfs -r -o`.  The directory is not created or populated by this
        module and must not live in the Nix store.
      '';
    };

    modem.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Start rmtfs, tqftpserv and then the MPSS modem at boot through
        `pagani-modem-start.service`.  MPSS crashes stay stopped; the script
        never writes stop/unbind to the modem remoteproc.
      '';
    };

    modemManager.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Enable ModemManager after the pagani modem start service.  Requires
        `cellular.modem.enable`; NetworkManager/APN configuration remains a
        host decision.
      '';
    };
  };

  config = lib.mkMerge [
    {
      assertions = lib.mkIf (cfg.enable || cfg.modemManager.enable) [
        {
          assertion = phonewave.source != null;
          message = ''
            hardware.pagani.phonewave.cellular requires
            hardware.pagani.phonewave.source to point at a Phonewave source
            tree containing services/modem/.
          '';
        }
        {
          assertion = !cfg.modemManager.enable || cfg.modem.enable;
          message = ''
            hardware.pagani.phonewave.cellular.modemManager.enable requires
            hardware.pagani.phonewave.cellular.modem.enable.
          '';
        }
      ];
    }

    (lib.mkIf (cfg.enable && phonewave.source != null) {
      # NetworkManager enables ModemManager via mkDefault when the desktop
      # profile is active.  Keep the modem manager off until explicitly
      # enabled here, while still letting a host override this default.
      networking.modemmanager.enable = lib.mkOverride 900 cfg.modemManager.enable;

      environment.systemPackages = [
        efsCopy
        linuxMsm.qrtr
        linuxMsm.rmtfs
        linuxMsm.tqftpserv
        linuxMsm.qmi-tools
      ];

      systemd.services.rmtfs = {
        description = "Qualcomm modem file system service (read-only EFS copy)";
        unitConfig = {
          ConditionPathExists = "/dev/qcom_rmtfs_mem1";
          ConditionDirectoryNotEmpty = cfg.efsDirectory;
        };
        serviceConfig = {
          Type = "exec";
          ExecStart = "${linuxMsm.rmtfs}/bin/rmtfs -r -o ${cfg.efsDirectory} -v";
          PrivateDevices = true;
          DevicePolicy = "closed";
          DeviceAllow = [ "/dev/qcom_rmtfs_mem1 rw" ];
          BindPaths = [ "/dev/qcom_rmtfs_mem1" ];
          ProtectSystem = "strict";
          ProtectHome = true;
          NoNewPrivileges = true;
          ProtectKernelTunables = true;
          ProtectKernelModules = true;
          PrivateTmp = true;
        };
      };

      systemd.services.tqftpserv = {
        description = "Qualcomm modem TFTP file server over QRTR";
        serviceConfig = {
          Type = "exec";
          ExecStart = "${linuxMsm.tqftpserv}/bin/tqftpserv";
          StateDirectory = "tqftpserv";
          PrivateDevices = true;
          DevicePolicy = "closed";
          ProtectSystem = "strict";
          ProtectHome = true;
          NoNewPrivileges = true;
          ProtectKernelTunables = true;
          PrivateTmp = true;
        };
      };

      systemd.services.pagani-modem-start = {
        description = "Start the pagani MPSS modem after rmtfs/tqftpserv";
        path = [
          pkgs.coreutils
          pkgs.gawk
          pkgs.systemd
          linuxMsm.qrtr
        ];
        requires = [
          "rmtfs.service"
          "tqftpserv.service"
        ];
        after = [
          "rmtfs.service"
          "tqftpserv.service"
        ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${modemStart}";
          TimeoutStartSec = 90;
        };
      };
    })

    (lib.mkIf (cfg.enable && phonewave.source != null && cfg.modem.enable) {
      systemd.services.pagani-modem-start.wantedBy = [ "multi-user.target" ];
    })

    (lib.mkIf (cfg.enable && phonewave.source != null && cfg.modemManager.enable) {
      systemd.services.ModemManager = {
        wants = [ "pagani-modem-start.service" ];
        after = [ "pagani-modem-start.service" ];
      };
    })
  ];
}
