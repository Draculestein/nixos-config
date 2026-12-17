{ inputs, ... }:
{
  flake-file.inputs.disko = {
    url = "github:nix-community/disko";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # Brings in the `disko.devices` options. Hosts include it next to their
  # layout; the disko CLI and nixos-anywhere read
  # `nixosConfigurations.<host>.config.disko.devices` either way.
  den.aspects.disko.nixos.imports = [ inputs.disko.nixosModules.default ];
}
