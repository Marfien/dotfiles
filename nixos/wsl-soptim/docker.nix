{ username, ... }:
let
  daemonSettings = {
    registry-mirrors = [ "https://docker.sopdock" ];
    insecure-registries = [ ];
    debug = false;
    experimental = false;
    default-address-pools = [
      {
        base = "10.200.200.0/24";
        size = 28;
      }
    ];
  };
in
{
  virtualisation.docker = {
    enable = true;
    daemon.settings = daemonSettings;
    rootless = {
      enable = true;
      setSocketVariable = true;
      daemon.settings = daemonSettings;
    };
  };
  users.extraGroups.docker.members = [ username ];
}
