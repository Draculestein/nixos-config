{ lib, ... }:
{
  # Zabbix 7.0 LTS server, nginx frontend and local PostgreSQL on whichever
  # host includes it (heimdall's `zabbix` microVM guest).
  den.aspects.zabbix-server = {
    settings = {
      hostname = lib.mkOption {
        type = lib.types.str;
        default = "zabbix";
        description = "nginx virtual host name of the frontend.";
      };
      openFirewall = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Open the frontend (80) and the active-agent port (10051).";
      };
    };

    nixos =
      { host, pkgs, ... }:
      let
        cfg = host.settings.zabbix-server;
        # Pin the LTS line; `pkgs.zabbix` follows the newest release.
        zabbix = pkgs.zabbix70;
      in
      {
        # database.createLocally (default): PostgreSQL over the local socket
        # with peer auth and the schema imported on first start; no password.
        services.zabbixServer = {
          enable = true;
          package = zabbix.server-pgsql;
          inherit (cfg) openFirewall;
        };

        services.zabbixWeb = {
          enable = true;
          package = zabbix.web;
          frontend = "nginx";
          inherit (cfg) hostname;
        };

        # zabbixWeb has no openFirewall option.
        networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ 80 ];

        # PHP's date.timezone comes from time.timeZone; users can pick their
        # own zone in their frontend profile.
        time.timeZone = lib.mkDefault "UTC";

        # Nightly logical dump into /var/backup/postgresql.
        services.postgresqlBackup = {
          enable = true;
          databases = [ "zabbix" ];
        };
      };
  };
}
