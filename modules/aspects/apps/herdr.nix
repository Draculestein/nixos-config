{ den, inputs, ... }:
{
  flake-file.inputs.llm-agents.url = "github:numtide/llm-agents.nix";

  # Herdr desktop app. The app wrapper already puts herdr-core on its own PATH;
  # herdr-core is also installed so `hc` / `herdr-core` work from a terminal.
  den.aspects.herdr = {
    includes = [ den.aspects.herdr-foreman ];

    homeManager =
      { pkgs, ... }:
      let
        llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
      in
      {
        home.packages = [
          llmAgents.herdr-app
          llmAgents.herdr-core
        ];
      };
  };
}
