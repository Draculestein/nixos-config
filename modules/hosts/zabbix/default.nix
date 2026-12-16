{ den, ... }:
{
  den.aspects.zabbix = {
    includes = [
      den._.hostname
      den.aspects.microvm-guest
      den.aspects.zabbix-server
      den.aspects.zabbix-agent
      den.aspects.journal-upload
    ];

    nixos = {
      system.stateVersion = "26.11";
      time.timeZone = "America/Denver";
    };
  };
}
