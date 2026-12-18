{ inputs, ... }:
{
  flake-file.inputs.herdr-foreman = {
    url = "github:Draculestein/herdr-foreman";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # Foreman layout for the Herdr app (mods, layout, herdr-annotator as its Changes panel).
  # beads (`bd`) is its task store: the board and the agents it dispatches both read and
  # write tasks through `bd`.
  den.aspects.herdr-foreman = {
    homeManager =
      { pkgs, ... }:
      {
        imports = [ inputs.herdr-foreman.homeManagerModules.default ];

        programs.herdr-foreman.enable = true;

        home.packages = [ inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.beads ];
      };
  };
}
