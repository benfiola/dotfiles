{
  home =
    {
      host,
      lib,
      pkgs,
      osConfig,
      ...
    }:
    let
      config = host.config;

      bundle = osConfig.environment.etc."ssl/certs/ca-certificates.crt".source;
      certsDir = "/usr/local/share/ca-certificates/dotfiles";
    in
    lib.mkIf (config.docker.enable && config.platform == "darwin") {
      home.packages = [
        pkgs.colima
        pkgs.docker
        pkgs.docker-buildx
        pkgs.docker-compose
      ];

      home.file.".colima/_templates/default.yaml" = {
        text = lib.generators.toYAML { } (
          {
            arch = "aarch64";
            cpu = 2;
            disk = 100;
            memory = 2;
            mounts = [
              {
                location = "~";
                writable = true;
              }
              {
                location = "/nix/store";
                writable = false;
              }
            ];
            nestedVirtualization = true;
            rosetta = true;
            runtime = "docker";
            vmType = "vz";
            provision = [
              {
                mode = "system";
                script = ''
                  rm -rf ${certsDir}
                  mkdir -p ${certsDir}
                  cp ${bundle} ${certsDir}/ca-certificates.crt
                  update-ca-certificates
                '';
              }
            ];
          }
          // config.docker.colima
        );
      };
    };

  nixos =
    { host, lib, ... }:
    let
      config = host.config;
    in
    lib.mkIf config.docker.enable (
      lib.mkMerge [
        { users.users.${config.user}.extraGroups = [ "docker" ]; }
        (
          if config.wsl then
            { wsl.docker-desktop.enable = true; }
          else
            {
              virtualisation.docker = {
                enable = true;
                daemon.settings.mtu = 1420;
              };
            }
        )
      ]
    );
}
