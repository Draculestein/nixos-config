{ lib, ... }:
{
  # Zabbix agent 2 (7.0 LTS), included on every `server` category host.
  den.aspects.zabbix-agent = {
    settings = {
      server = lib.mkOption {
        type = lib.types.str;
        default = "10.0.50.90";
        description = "Zabbix server: passive-check allow-list and active-check target.";
      };
      pskFile = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = ''
          Root-readable file holding the hex PSK (`openssl rand -hex 32`);
          `null` leaves the agent unencrypted. Bare metal: a SOPS path such as
          `/run/secrets/zabbix/psk-<host>`. MicroVM guest: pass it through
          `microvm-guest.secrets` as `/run/credentials/@system/<name>`.
        '';
      };
      pskIdentity = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "PSK identity; defaults to `PSK <hostname>`. Must match the frontend host's Encryption tab.";
      };
    };

    nixos =
      { host, config, pkgs, ... }:
      let
        cfg = host.settings.zabbix-agent;
        hostName = config.networking.hostName;
      in
      {
        services.zabbixAgent = {
          enable = true;
          # Agents must not be newer than the server.
          package = pkgs.zabbix70.agent2;
          inherit (cfg) server;
          settings = {
            # Must equal the host name configured in the frontend.
            Hostname = hostName;
            ServerActive = cfg.server;
          }
          // lib.optionalAttrs (cfg.pskFile != null) {
            TLSConnect = "psk";
            TLSAccept = "psk";
            TLSPSKIdentity = if cfg.pskIdentity != null then cfg.pskIdentity else "PSK ${hostName}";
            TLSPSKFile = "/run/credentials/zabbix-agent.service/psk";
          };
        };

        # systemd reads the file as root and exposes it to the agent user only.
        systemd.services.zabbix-agent.serviceConfig.LoadCredential =
          lib.mkIf (cfg.pskFile != null) [ "psk:${cfg.pskFile}" ];

        # Passive checks from the server only, instead of openFirewall's any-source rule.
        networking.firewall.extraInputRules = ''
          ip saddr ${cfg.server} tcp dport ${toString config.services.zabbixAgent.listen.port} accept
        '';
      };
  };
}
