{ den, inputs, ... }:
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
      den.aspects.openssh-server
      den.aspects.incus
    ];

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

        # Router ports belong to the manually managed OPNsense VM's Incus
        # bridges; the host never configures addresses on them.
        networking.networkmanager.unmanaged = [
          "interface-name:enp6s0"
          "interface-name:enp5s0"
        ];
        networking.interfaces.enp6s0.useDHCP = false;
        networking.interfaces.enp5s0.useDHCP = false;
        boot.kernel.sysctl."net.ipv6.conf.enp6s0.disable_ipv6" = 1;
        boot.kernel.sysctl."net.ipv6.conf.enp5s0.disable_ipv6" = 1;

        # Bridged guest addresses intentionally have no routes on the host.
        networking.firewall.extraReversePathFilterRules = ''
          iifname { "opnsense-wan", "opnsense-lan" } accept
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
