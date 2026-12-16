{ den, ... }:
{
  den.aspects.logs = {
    includes = [
      den._.hostname
      den.aspects.microvm-guest
      den.aspects.victorialogs
      den.aspects.journal-upload
    ];

    nixos = {
      system.stateVersion = "26.11";
      time.timeZone = "America/Denver";
    };
  };
}
