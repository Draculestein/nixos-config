{ den, lib, ... }:
let
  # Must match Administration > General > Autoregistration in the frontend;
  # autoregistered hosts inherit this identity and key.
  pskIdentity = "PSK autoreg";
in
{
  # Zabbix agent 2 (7.0 LTS), included on every `server` category host.
  # Agents announce their categories as HostMetadata so a frontend
  # autoregistration action ("Host metadata contains server") adds them.
  den.aspects.zabbix-agent = {
    includes = [ den.aspects.secrets ];

    settings = {
      server = lib.mkOption {
        type = lib.types.str;
        default = "10.0.50.90";
        description = "Zabbix server: passive-check allow-list and active-check target.";
      };
      psk = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = ''
          Encrypt with the shared autoregistration PSK from SOPS key
          `zabbix/psk` (`openssl rand -hex 32`). Disable for agents that
          only talk to the server over loopback.
        '';
      };
    };

    nixos =
      {
        host,
        config,
        pkgs,
        ...
      }:
      let
        cfg = host.settings.zabbix-agent;
      in
      lib.mkMerge [
        {
          services.zabbixAgent = {
            enable = true;
            # Agents must not be newer than the server.
            package = pkgs.zabbix70.agent2;
            inherit (cfg) server;
            settings = {
              # Must equal the host name configured in the frontend.
              Hostname = config.networking.hostName;
              ServerActive = cfg.server;
            }
            // lib.optionalAttrs (host.category != [ ]) {
              HostMetadata = lib.concatStringsSep " " host.category;
            };
          };

          # Passive checks from the server only, instead of openFirewall's any-source rule.
          networking.firewall.extraInputRules = ''
            ip saddr ${cfg.server} tcp dport ${toString config.services.zabbixAgent.listen.port} accept
          '';
        }
        (lib.mkIf cfg.psk {
          # Root-owned; systemd exposes it to the agent user via LoadCredential.
          sops.secrets."zabbix/psk" = { };
          systemd.services.zabbix-agent.serviceConfig.LoadCredential = [
            "psk:${config.sops.secrets."zabbix/psk".path}"
          ];
          services.zabbixAgent.settings = {
            TLSConnect = "psk";
            TLSAccept = "psk";
            TLSPSKIdentity = pskIdentity;
            TLSPSKFile = "/run/credentials/zabbix-agent.service/psk";
          };
        })
      ];
  };
}
