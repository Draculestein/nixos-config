{ den, inputs, ... }:
{
  den.hosts.x86_64-linux = {
    AlbertProP16 = {
      description = "ASUS H7606";
      category = [ "laptop" ];
      users.albertjul = { };
    };
    heimdall = {
      description = "Lenovo Thinkcentre M720Q Tiny";
      category = [ "server" ];
      instantiate = inputs.nixpkgs-stable.lib.nixosSystem;
      home-manager.module = inputs.home-manager-stable.nixosModules.home-manager;
      deploy.hostname = "heimdall";
      settings.incus.storagePool = {
        driver = "zfs";
        config.source = "zroot/incus";
      };
      microvm.guests = [
        den.hosts.x86_64-linux.dns
        den.hosts.x86_64-linux.zabbix
        den.hosts.x86_64-linux.logs
      ];
      users.albertjul = {
        aspect = den.aspects.heimdall-admin;
        classes = [ "user" ];
      };
    };

    mimir = {
      description = "HP EliteDesk 800 G2 SFF";
      category = [ "server" ];
      instantiate = inputs.nixpkgs-stable.lib.nixosSystem;
      home-manager.module = inputs.home-manager-stable.nixosModules.home-manager;
      deploy.hostname = "mimir";
      settings.incus.storagePool = {
        driver = "zfs";
        config.source = "zroot/incus";
      };
      users.albertjul = {
        aspect = den.aspects.heimdall-admin;
        classes = [ "user" ];
      };
    };

    # Zabbix server, a microVM guest of heimdall on the SERVERS VLAN.
    zabbix = {
      description = "Zabbix server microVM";
      intoAttr = [ ]; # built by heimdall, not a nixosConfiguration
      settings = {
        microvm-guest = {
          bridge = "br-lan";
          vlan = 50;
          address = "10.0.50.90";
          gateway = "10.0.50.1";
          nameservers = [ "10.0.50.53" ];
          mac = "02:00:00:00:50:90";
          vcpu = 2;
          mem = 3072;
          varSize = 20480;
        };
        # Monitors itself over loopback, matching the frontend's default
        # "Zabbix server" host (agent interface 127.0.0.1); no PSK needed.
        zabbix-agent = {
          server = "127.0.0.1";
          psk = false;
        };
      };
    };

    # VictoriaLogs, a microVM guest of heimdall on the SERVERS VLAN.
    logs = {
      description = "VictoriaLogs microVM";
      intoAttr = [ ]; # built by heimdall, not a nixosConfiguration
      settings = {
        microvm-guest = {
          bridge = "br-lan";
          vlan = 50;
          address = "10.0.50.91";
          gateway = "10.0.50.1";
          nameservers = [ "10.0.50.53" ];
          mac = "02:00:00:00:50:91";
          mem = 1024;
          varSize = 20480;
        };
        victorialogs = {
          # Leaves ~4 GiB of the 20 GiB /var for the journal and the rest.
          maxDiskSpaceUsage = "16GiB";
          # OPNsense: System > Settings > Logging > Remote.
          syslogPort = 5140;
        };
        journal-upload.url = "http://127.0.0.1:9428";
      };
    };

    # Technitium DNS, a microVM guest of heimdall on the SERVERS VLAN.
    dns = {
      description = "Technitium DNS microVM";
      intoAttr = [ ]; # built by heimdall, not a nixosConfiguration
      settings = {
        microvm-guest = {
          bridge = "br-lan";
          vlan = 50;
          address = "10.0.50.53";
          gateway = "10.0.50.1";
          nameservers = [ "127.0.0.1" ];
          mac = "02:00:00:00:50:53";
          mem = 1024;
          varSize = 4096;
          secrets.technitium-admin-password = "technitium/admin-password";
        };
        technitium.adminPasswordFile = "/run/credentials/@system/technitium-admin-password";
      };
    };
  };
}
