{ den, ... }:
{
  # Included automatically on hosts with `category = [ "server" ]`.
  den.aspects.category.provides.server = {
    includes = [
      den.aspects.openssh-server
    ];
  };
}
