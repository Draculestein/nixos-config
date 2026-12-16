{ den, ... }:
{
  den.aspects.dns = {
    includes = [
      den._.hostname
      den.aspects.microvm-guest
      den.aspects.technitium
      den.aspects.journal-upload
    ];

    nixos = {
      system.stateVersion = "26.05";
      time.timeZone = "America/Denver";
    };
  };
}
