{
  den,
  inputs,
  lib,
  ...
}:
let
  # Hosts that opt into deploy-rs, across every system, keyed by name
  # (names are already unique: they share `nixosConfigurations`).
  deployHosts = lib.filterAttrs (_: host: host.deploy.hostname != null) (
    lib.concatMapAttrs (_: hosts: hosts) den.hosts
  );

  # deploy-rs only ships a lib/app for the systems it supports.
  deploySystems = lib.filter (system: inputs.deploy-rs.lib ? ${system}) den.systems;
in
{
  # deploy-rs nodes are built in one place from `den.hosts`, as den's
  # flake-outputs guide recommends: the `flake` class merges only one level
  # deep, so per-host `flake.deploy.nodes.<host>` definitions would clobber
  # each other. Hosts opt in with `deploy.hostname`. This is a host option,
  # not an aspect setting: the settings type walks `den.aspects`, so reading
  # settings from this aspect's own `flake` content would recurse.
  den.schema.host.imports = [
    {
      options.deploy.hostname = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "SSH address deploy-rs targets; `null` leaves the host out.";
      };
    }
  ];

  # A module function, not an attrset: `_settings-type.nix` descends into
  # attrset keys it doesn't know as classes (`flake` is an output route, not
  # a registered class) and would walk into the activation derivations.
  den.aspects.deploy.flake = { ... }: {
    flake.deploy.nodes = lib.mapAttrs (name: host: {
      inherit (host.deploy) hostname;
      sshUser = "albertjul";
      sudo = "sudo -n -u";
      autoRollback = true;
      magicRollback = true;
      profiles.system = {
        user = "root";
        # The activation helper must match the target's architecture.
        path = inputs.deploy-rs.lib.${host.system}.activate.nixos inputs.self.nixosConfigurations.${name};
      };
    }) deployHosts;
  };
  den.schema.flake.includes = [ den.aspects.deploy ];

  # Keep the CLI and activation helper on the same locked deploy-rs revision.
  flake.apps = lib.genAttrs deploySystems (system: {
    deploy-rs = inputs.deploy-rs.apps.${system}.default;
  });

  # Each system checks only its own nodes, so `nix flake check` on x86_64
  # never has to build an aarch64 activation closure.
  flake.checks = lib.genAttrs deploySystems (
    system:
    inputs.deploy-rs.lib.${system}.deployChecks (
      inputs.self.deploy
      // {
        nodes = lib.filterAttrs (name: _: deployHosts.${name}.system == system) inputs.self.deploy.nodes;
      }
    )
  );
}
