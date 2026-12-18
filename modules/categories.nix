{ den, lib, ... }:
let
  # Category aspects live at `den.aspects.category.provides.<name>`.
  # A category without one is still a valid label that aspects can read
  # as `lib.elem "<name>" host.category`.
  categoryAspects = den.aspects.category.provides;
in
{
  den.schema.host.imports = [
    {
      options.category = lib.mkOption {
        type = lib.types.listOf (
          lib.types.enum [
            "server"
            "laptop"
          ]
        );
        default = [ ];
        description = ''
          Host categories, e.g. `[ "server" ]`. Each listed category with a
          `den.aspects.category.provides.<name>` aspect includes it.
        '';
      };
    }
  ];

  den.policies.host-to-category =
    { host, ... }:
    map (c: den.lib.policy.include categoryAspects.${c}) (
      lib.filter (c: categoryAspects ? ${c}) host.category
    );

  den.schema.host.includes = [ den.policies.host-to-category ];
}
