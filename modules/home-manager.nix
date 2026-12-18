{ den, lib, ... }:
{
  flake-file.inputs.home-manager = {
    url = "github:nix-community/home-manager/master";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake-file.inputs.home-manager-stable = {
    url = "github:nix-community/home-manager/release-26.05";
    inputs.nixpkgs.follows = "nixpkgs-stable";
  };

  den.default.includes = [
    den.aspects.homeManager
    den._.define-user
    den._.self'
    den._.inputs'
  ];

  den.schema.user.classes = lib.mkDefault [ "homeManager" ];
  den.schema.hm-host.includes = [
    { nixos.home-manager.useGlobalPkgs = true; }
  ];

  den.aspects.homeManager.homeManager = { config, ... }: {
    targets.genericLinux.enable = true;
    # NixOS provides /run/opengl-driver (hardware.graphics); HM's non-NixOS driver setup would replace it.
    targets.genericLinux.gpu.enable = false;
    xdg.mime.enable = true;
    xdg.systemDirs.data = [ "${config.home.homeDirectory}/.nix-profile/share/applications" ];

    programs.bash.enable = true;
    programs.vim.enable = true;

    # Let home-manager install and manage itself
    programs.home-manager.enable = true;
  };
}
