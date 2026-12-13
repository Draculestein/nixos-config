{ den, inputs, ... }:
{
  # Keep the CLI and activation helper on the same locked deploy-rs revision.
  flake.apps.x86_64-linux.deploy-rs = inputs.deploy-rs.apps.x86_64-linux.default;
  flake.checks.x86_64-linux = inputs.deploy-rs.lib.x86_64-linux.deployChecks inputs.self.deploy;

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
      settings = {
        incus.storagePool = {
          driver = "zfs";
          config.source = "zroot/incus";
        };
        zabbix-agent.pskFile = "/run/secrets/zabbix/psk-heimdall";
      };
      microvm.guests = [
        den.hosts.x86_64-linux.dns
        den.hosts.x86_64-linux.zabbix
      ];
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
        # "Zabbix server" host (agent interface 127.0.0.1).
        zabbix-agent.server = "127.0.0.1";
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
