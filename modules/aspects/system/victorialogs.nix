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
      openFirewall = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Open the port. VictoriaLogs has no auth: anyone reaching it can read and write logs.";
      };
    };

    nixos =
      { host, ... }:
      let
        cfg = host.settings.victorialogs;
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
          ) "-retention.maxDiskSpaceUsageBytes=${cfg.maxDiskSpaceUsage}";
        };

        networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ cfg.port ];
      };
  };
}
