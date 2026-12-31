{
  config,
  lib,
  pkgs,
  ...
}:

let
  source = import ./source.nix { inherit pkgs; };
  efsDirectory = "/var/lib/pagani-cellular/modem-efs";
  linuxMsm = import ./linux-msm.nix {
    inherit lib pkgs source;
  };
  dmail = import ./dmail.nix {
    inherit lib pkgs source;
  };

  efsCopy = pkgs.writeShellScriptBin "pagani-cellular-efs-copy" ''
    set -eu
    export PATH=${lib.makeBinPath [ pkgs.coreutils ]}:$PATH
    dest="''${1:-${efsDirectory}}"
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
  assertions = [
    {
      assertion = !config.networking.modemmanager.enable;
      message = ''
        The OnePlus 13T (pagani) profile owns the modem through dmail and
        conflicts with networking.modemmanager.enable = true.
      '';
    }
  ];

  networking.modemmanager.enable = lib.mkOverride 900 false;

  # dmail sets the cellular link's DNS servers through systemd-resolved.
  # NetworkManager hands Wi-Fi DNS to resolved; Tailscale uses resolved's
  # D-Bus manager when it is present.
  services.resolved.enable = true;
  networking.resolvconf.enable = false;
  networking.networkmanager.dns = "systemd-resolved";

  environment.systemPackages = [
    efsCopy
    linuxMsm.qrtr
    linuxMsm.rmtfs
    linuxMsm.tqftpserv
    dmail
  ];

  users.groups.dmail = { };

  services.dbus.packages = [ dmail ];

  environment.etc."dmail/device.toml" = {
    source = "${source}/devices/pagani/boot/tail/dmail/device.toml";
    mode = "0644";
  };

  systemd.services.rmtfs = {
    description = "Qualcomm modem file system service (read-only EFS copy)";
    unitConfig = {
      ConditionPathExists = "/dev/qcom_rmtfs_mem1";
      ConditionDirectoryNotEmpty = efsDirectory;
    };
    serviceConfig = {
      Type = "exec";
      ExecStart = "${linuxMsm.rmtfs}/bin/rmtfs -r -o ${efsDirectory}";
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

  systemd.services.tqftpserv-stock = {
    description = "Lay out persist/fsg files for the Qualcomm modem TFTP server";
    before = [ "tqftpserv.service" ];
    path = [
      pkgs.coreutils
      pkgs.gnused
      pkgs.util-linux
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${linuxMsm.tqftpserv}/libexec/tqftpserv-stock /run/tqftpserv/fsg /var/lib/tqftpserv";
      StateDirectory = "tqftpserv";
      StateDirectoryMode = "0700";
      RuntimeDirectory = "tqftpserv";
      RuntimeDirectoryMode = "0755";
      ReadWritePaths = [
        "/run/tqftpserv"
        "/var/lib/tqftpserv"
      ];
      ProtectSystem = "strict";
      ProtectHome = true;
      NoNewPrivileges = true;
      ProtectKernelTunables = true;
      PrivateTmp = true;
    };
  };

  systemd.services.tqftpserv = {
    description = "Qualcomm modem TFTP file server over QRTR";
    wants = [ "tqftpserv-stock.service" ];
    after = [ "tqftpserv-stock.service" ];
    serviceConfig = {
      Type = "exec";
      ExecStart = "${linuxMsm.tqftpserv}/bin/tqftpserv";
      StateDirectory = "tqftpserv";
      StateDirectoryMode = "0700";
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

  systemd.services.dmail = {
    description = "Phonewave dmail modem service (pagani)";
    wantedBy = [ "multi-user.target" ];
    wants = [ "pagani-modem-start.service" ];
    requires = [ "pagani-modem-start.service" ];
    after = [
      "dbus.service"
      "pagani-modem-start.service"
    ];
    conflicts = [ "ModemManager.service" ];
    path = [ pkgs.curl ];
    serviceConfig = {
      Type = "exec";
      ExecStart = "${dmail}/bin/dmail";
      ExecReload = "${pkgs.coreutils}/bin/kill -HUP $MAINPID";
      Restart = "on-failure";
      RestartSec = 2;
      TimeoutStopSec = 15;
      StateDirectory = "dmail";
      StateDirectoryMode = "0700";
      RuntimeDirectory = "dmail";
      RuntimeDirectoryMode = "0755";
      RuntimeDirectoryPreserve = "yes";
      NoNewPrivileges = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      ProtectControlGroups = true;
      CapabilityBoundingSet = "~CAP_SYS_MODULE";
      SystemCallFilter = [ "~@module" ];
      ProtectKernelLogs = true;
      RestrictAddressFamilies = [
        "AF_UNIX"
        "AF_NETLINK"
        "AF_QIPCRTR"
        "AF_INET"
        "AF_INET6"
      ];
      RestrictSUIDSGID = true;
      LockPersonality = true;
      UMask = "0077";
    };
  };
}
