{ den, inputs, ... }:
let
  # VLANs tagged on the switch port, on top of the untagged base LAN that
  # carries the host itself. Guests join them as access ports via br-lan.
  # 50 SERVERS.
  lanVlans = [ 50 ];
in
{
  den.aspects.mimir = {
    includes = [
      den._.hostname
      den.aspects.incus
    ];

    # Guests (microVMs) may join br-lan as VLAN access ports.
    bridges = {
      name = "br-lan";
      unit = "systemd-networkd.service";
      vlans = lanVlans;
    };

    nixos =
      {
        lib,
        pkgs,
        modulesPath,
        ...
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
        time.timeZone = "America/Denver";
        system.stateVersion = "26.11";

        hardware.enableRedistributableFirmware = true;
        nix.settings.experimental-features = [
          "nix-command"
          "flakes"
        ];
        # Closure copying precedes sudo-backed activation. This administrator
        # already has passwordless root access; allow unsigned local builds.
        nix.settings.trusted-users = [ "albertjul" ];
        # Stable, unique ZFS identity; keep this across reinstalls.
        networking.hostId = "d7249f06";
        services.zfs.autoScrub.enable = true;

        # Single onboard NIC (Intel I219-LM, e1000e) on a trunk port: untagged
        # base LAN for the host, tagged `lanVlans` for guests. The host lives
        # on the bridge itself (PVID 1); the NIC is only a bridge port.
        networking.useNetworkd = true;
        networking.useDHCP = false;
        systemd.network = {
          enable = true;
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
            address = [ "10.0.0.120/24" ];
            gateway = [ "10.0.0.1" ];
            dns = [ "10.0.50.53" ];
            networkConfig.ConfigureWithoutCarrier = true;
          };
          # Matched by driver: the onboard port's name was never recorded.
          networks."10-uplink" = {
            matchConfig.Driver = "e1000e";
            networkConfig = {
              Bridge = "br-lan";
              LinkLocalAddressing = "no";
            };
            linkConfig.RequiredForOnline = "enslaved";
            # networkd sets exactly this list on the uplink.
            bridgeVLANs = [
              {
                PVID = 1;
                EgressUntagged = 1;
              }
            ]
            ++ map (vlan: { VLAN = vlan; }) lanVlans;
          };
        };
      };
  };
}
