{ lib, ... }:
{
  # Ships the systemd journal to VictoriaLogs over its journald endpoint.
  # systemd-journal-upload keeps a cursor in /var/lib/systemd/journal-upload,
  # so it resumes after downtime instead of resending everything.
  den.aspects.journal-upload = {
    settings = {
      url = lib.mkOption {
        type = lib.types.str;
        default = "http://10.0.50.91:9428";
        description = "Base URL of the VictoriaLogs server.";
      };
    };

    nixos =
      { host, ... }:
      {
        services.journald.upload = {
          enable = true;
          settings.Upload.URL = "${host.settings.journal-upload.url}/insert/journald";
        };
      };
  };
}
