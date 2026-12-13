{ den, inputs, ... }:
let
  # LAN trunk VLANs: 10 DMZ, 20 USER, 30 IOT, 40 GUEST, 50 SERVERS.
  # Must match the OPNsense profile's `lan` vlan.tagged (edit that with the VM stopped).
  lanVlans = [ 10 20 30 40 50 ];
in
{

  # Den owns host instantiation; deploy the resulting stable NixOS configuration.
  flake.deploy.nodes.heimdall = {
    hostname = "heimdall";
    sshUser = "albertjul";
    sudo = "sudo -n -u";
    autoRollback = true;
    magicRollback = true;
    profiles.system = {
      user = "root";
      path = inputs.deploy-rs.lib.x86_64-linux.activate.nixos inputs.self.nixosConfigurations.heimdall;
    };
  };

  den.aspects.heimdall = {
    includes = [
      den._.hostname
      den.aspects.incus
      den.aspects.secrets
    ];

    # Guests (e.g. the Technitium microVM) may join br-lan as VLAN access ports.
    bridges = {
      name = "br-lan";
      unit = "systemd-networkd.service";
      vlans = lanVlans;
    };

    nixos =
      { config
      , lib
      , pkgs
      , modulesPath
      , ...
      }:
      {
        imports = [
          (modulesPath + "/installer/scan/not-detected.nix")
          inputs.nixos-hardware.nixosModules.common-cpu-intel
          inputs.nixos-hardware.nixosModules.common-pc-ssd
        ];

        boot = {
          loader.systemd-boot.enable = true;
          loader.efi.canTouchEfiVariables = true;

          initrd.availableKernelModules = [
            "xhci_pci"
            "ahci"
            "nvme"
            "usbhid"
            "usb_storage"
            "sd_mod"
          ];
          initrd.kernelModules = [ ];
          kernelModules = [ "kvm-intel" ];
          extraModulePackages = [ ];
          # Nixpkgs' default follows the stable LTS kernel, not linuxPackages_latest.
          kernelPackages = pkgs.linuxPackages;
          zfs.forceImportRoot = false;
        };

        nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

        hardware.enableRedistributableFirmware = true;
        nix.settings.experimental-features = [ "nix-command" "flakes" ];
        # Closure copying precedes sudo-backed activation. This administrator
        # already has passwordless root access; allow unsigned local builds.
        nix.settings.trusted-users = [ "albertjul" ];
        # Stable, unique ZFS identity; keep this across reinstalls.
        networking.hostId = "8425e349";
        services.zfs.autoScrub.enable = true;
        networking.networkmanager.enable = true;

        # Zabbix agent PSK; root-owned, the agent reads it via LoadCredential.
        sops.secrets."zabbix/psk-heimdall" = { };

        # Router ports belong to the manually managed OPNsense VM; the host
        # never configures addresses on them. WAN stays on the Incus bridge
        # `opnsense-wan`; the LAN trunk is the networkd bridge `br-lan` below.
        networking.networkmanager.unmanaged = [
          "interface-name:enp6s0"
          "interface-name:enp5s0"
          "interface-name:br-lan"
        ];
        networking.interfaces.enp6s0.useDHCP = false;
        networking.interfaces.enp5s0.useDHCP = false;
        boot.kernel.sysctl."net.ipv6.conf.enp6s0.disable_ipv6" = 1;
        boot.kernel.sysctl."net.ipv6.conf.enp5s0.disable_ipv6" = 1;

        # LAN trunk bridge for OPNsense. Incus attaches the VM with
        # `nictype: bridged, parent: br-lan` and allows its `vlan.tagged`
        # VLANs on the tap; the uplink's VLANs are declared here so they
        # survive reboots. The VLAN list must match the profile's vlan.tagged.
        systemd.network = {
          enable = true;
          # NetworkManager owns host connectivity (eno1); br-lan never comes "online".
          wait-online.enable = false;
          netdevs."10-br-lan" = {
            netdevConfig = {
              Name = "br-lan";
              Kind = "bridge";
            };
            bridgeConfig = {
              VLANFiltering = true;
              DefaultPVID = 1;
            };
          };
          networks."10-br-lan" = {
            matchConfig.Name = "br-lan";
            networkConfig = {
              LinkLocalAddressing = "no";
              IPv6AcceptRA = false;
              ConfigureWithoutCarrier = true;
            };
            linkConfig.RequiredForOnline = "no";
          };
          networks."10-enp5s0" = {
            matchConfig.Name = "enp5s0";
            networkConfig = {
              Bridge = "br-lan";
              LinkLocalAddressing = "no";
            };
            linkConfig.RequiredForOnline = "no";
            # Untagged base LAN (PVID 1) plus tagged 10 DMZ, 20 USER,
            # 30 IOT, 40 GUEST, 50 SERVERS. networkd sets exactly this list.
            bridgeVLANs = [
              { PVID = 1; EgressUntagged = 1; }
            ] ++ map (vlan: { VLAN = vlan; }) lanVlans;
          };
        };
        boot.kernel.sysctl."net.ipv6.conf.br-lan.disable_ipv6" = 1;
        # incusd autostarts OPNsense; its `parent: br-lan` must already exist.
        systemd.services.incus = {
          wants = [ "sys-subsystem-net-devices-br\\x2dlan.device" ];
          after = [ "sys-subsystem-net-devices-br\\x2dlan.device" ];
        };

        # Bridged guest addresses intentionally have no routes on the host.
        networking.firewall.extraReversePathFilterRules = ''
          iifname { "opnsense-wan", "br-lan" } accept
        '';
        networking.nftables.tables.opnsense-host-isolation = {
          family = "inet";
          content = ''
            chain input {
              type filter hook input priority -10; policy accept;
              iifname { "opnsense-wan", "enp6s0" } drop
            }
          '';
        };
      };
  };
}
