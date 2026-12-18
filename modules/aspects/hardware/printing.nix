{ den, ... }:
{
  den.aspects.printing = {
    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      {
        services.printing = {
          enable = true;
          drivers = with pkgs; [
            epson-escpr
            epson-escpr2
          ];
        };

        services.avahi = {
          enable = true;
          nssmdns4 = true;
          openFirewall = true;
        };

        # The module's CapabilityBoundingSet drops CAP_DAC_OVERRIDE, so avahi's
        # pre-privilege-drop root phase can't unlink a stale PID file in the
        # avahi-owned /run/avahi-daemon; after one unclean exit every start fails
        # with "Failed to create PID file: File exists". `+` runs outside the
        # sandbox. Drop once https://github.com/NixOS/nixpkgs/issues/554650 is fixed.
        systemd.services.avahi-daemon.serviceConfig.ExecStartPre =
          "+${pkgs.coreutils}/bin/rm -f /run/avahi-daemon/pid";

        hardware.sane = {
          enable = true;
          extraBackends = [
            pkgs.epsonscan2
          ];
        };
      };
  };
}
