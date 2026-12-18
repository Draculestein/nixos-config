{ den, ... }:
{
  den.aspects.AlbertProP16.nixos = { pkgs, config, ... }: {
    hardware.graphics = {
      enable = true;
      enable32Bit = true;

      extraPackages = with pkgs; [
        nvidia-vaapi-driver
      ];
    };

    services.xserver.videoDrivers = [
      "amdgpu"
      "nvidia"
    ];

    hardware.nvidia = {
      package = config.boot.kernelPackages.nvidiaPackages.stable;
      modesetting.enable = true;
      nvidiaSettings = true;

      powerManagement.enable = true;
      powerManagement.finegrained = true;
      dynamicBoost.enable = true;

      open = true;

      prime = {
        amdgpuBusId = "PCI:66:0:0";
        nvidiaBusId = "PCI:65:0:0";

        offload = {
          enable = true;
          enableOffloadCmd = true;
        };
      };
    };

    hardware.nvidia-container-toolkit.enable = true;

    # amdgpu PSR-SU (Panel Self Refresh) on Strix Point / DCN 3.5 freezes the
    # internal eDP-1 panel (screen sticks on a stale frame; niri logs
    # "missing surface in vblank callback"). 0x10 = DC_DISABLE_PSR.
    boot.kernelParams = [
      "nvidia.NVreg_TemporaryFilePath=/var/tmp"
      "amdgpu.dcdebugmask=0x10"
    ];
    # Stable render-node path for niri's render-drm-device. card*/renderD*
    # numbers swap between boots depending on driver load order. Match the
    # render node, not card*: simpledrm's boot framebuffer also registers a
    # card* under 0000:66:00.0 and could claim the link.
    services.udev.extraRules = ''
      KERNEL=="renderD*", \
      KERNELS=="0000:66:00.0", \
      SUBSYSTEM=="drm", \
      SUBSYSTEMS=="pci", \
      SYMLINK+="dri/amd-igpu-render"
    '';

  };
}
