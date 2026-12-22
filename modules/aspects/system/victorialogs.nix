{ lib, ... }:
{
  # VictoriaLogs on whichever host includes it (heimdall's `logs` microVM
  # guest). Hosts ship their journal here via the `journal-upload` aspect.
  # Web UI: http://<host>:<port>/select/vmui/
  den.aspects.victorialogs = {
    settings = {
      port = lib.mkOption {
        type = lib.types.port;
        default = 9428;
        description = "HTTP port for ingestion, queries and the web UI.";
      };
      retentionPeriod = lib.mkOption {
        type = lib.types.str;
        default = "30d";
        description = "Logs older than this are dropped (`-retentionPeriod`).";
      };
      maxDiskSpaceUsage = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "16GiB";
        description = ''
          Drop the oldest days once storage exceeds this size
          (`-retention.maxDiskSpaceUsageBytes`). Keep it below the size of
          the volume holding /var/lib.
        '';
      };
      syslogPort = lib.mkOption {
        type = lib.types.nullOr lib.types.port;
        default = null;
        example = 5140;
        description = ''
          Accept RFC3164/RFC5424 syslog on this TCP and UDP port, for devices
          that cannot run systemd-journal-upload (e.g. OPNsense). Must be
          >= 1024: the service has no CAP_NET_BIND_SERVICE.
        '';
      };
      openFirewall = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Open the HTTP and syslog ports. VictoriaLogs has no auth: anyone reaching it can read and write logs.";
      };
    };

    nixos =
      { host, ... }:
      let
        cfg = host.settings.victorialogs;
        syslog = cfg.syslogPort != null;
        syslogPort = toString cfg.syslogPort;
      in
      {
        services.victorialogs = {
          enable = true;
          listenAddress = ":${toString cfg.port}";
          extraOptions = [
            "-retentionPeriod=${cfg.retentionPeriod}"
          ]
          ++ lib.optional (
            cfg.maxDiskSpaceUsage != null
          ) "-retention.maxDiskSpaceUsageBytes=${cfg.maxDiskSpaceUsage}"
          ++ lib.optionals syslog [
            "-syslog.listenAddr.tcp=:${syslogPort}"
            "-syslog.listenAddr.udp=:${syslogPort}"
            # Default streams include proc_id, which makes a new stream per
            # restarted daemon; per host and program is enough.
            ''-syslog.streamFields.tcp=["hostname","app_name"]''
            # UDP senders are small devices (APs, switches): BusyBox syslogd
            # omits the hostname, so the sender IP identifies them, and their
            # RFC3164 timestamps lack a year and drift when their NTP fails.
            ''-syslog.streamFields.udp=["hostname","app_name","remote_ip"]''
            "-syslog.useRemoteIP.udp=true"
            "-syslog.useLocalTimestamp.udp=true"
          ];
        };

        networking.firewall = lib.mkIf cfg.openFirewall {
          allowedTCPPorts = [ cfg.port ] ++ lib.optional syslog cfg.syslogPort;
          allowedUDPPorts = lib.optional syslog cfg.syslogPort;
        };
      };
  };
}
