{ den, ... }:
{
  den.aspects.niri.provides.idle = {
    homeManager = { pkgs, ... }: {
      custom.hypridle.configs.niri = {
        afterSleepCmd = "niri msg action power-on-monitors";
        # Powering off outputs while the HP M24h is on the NVIDIA HDMI port
        # leaves its EDID unreadable afterwards (driver 620.73.04; worked on
        # 595.112.07): the monitor drops to fallback 1024x768 modes or
        # disconnects until replugged into another source. Skip the power-off
        # while it is connected; the idle dim still applies.
        # See docs/hdmi-hp-m24h-research.md.
        dpmsOffCmd = toString (
          pkgs.writeShellScript "niri-dpms-off" ''
            if niri msg --json outputs \
              | ${pkgs.jq}/bin/jq -e 'any(.[]; .make == "HP Inc." and .model == "HP M24h")' >/dev/null; then
              exit 0
            fi
            exec niri msg action power-off-monitors
          ''
        );
        dpmsOnCmd = "niri msg action power-on-monitors";
        compositorService = "niri.service";
      };
    };
  };
}
