{ den, ... }:
{
  den.aspects.orca-slicer = {
    homeManager = { pkgs, ... }: {
      home.packages = [
        # The Device tab is a WebKitGTK webview; its DMA-BUF renderer draws a
        # blank pane on Wayland with the NVIDIA PRIME stack loaded. Pin the
        # native Wayland backend so it never falls back to xwayland-satellite.
        (pkgs.symlinkJoin {
          name = "orca-slicer-${pkgs.orca-slicer.version}";
          paths = [ pkgs.orca-slicer ];
          nativeBuildInputs = [ pkgs.makeWrapper ];
          postBuild = ''
            wrapProgram $out/bin/orca-slicer \
              --set GDK_BACKEND wayland \
              --set WEBKIT_DISABLE_DMABUF_RENDERER 1
          '';
        })
      ];
    };
  };
}
