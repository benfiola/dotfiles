{
  nixos =
    { host, lib, ... }:
    let
      config = host.config;
      certificates = lib.optionals config.trust.enable config.trust.certificates;
    in
    {
      security.pki.certificateFiles = certificates;
    };

  darwin =
    { host, lib, pkgs, config, ... }:
    let
      hostConfig = host.config;
      certificates = lib.optionals hostConfig.trust.enable hostConfig.trust.certificates;
      keychain = "/Library/Keychains/dotfiles-trust.keychain-db";
      trustSync = pkgs.callPackage ../../packages/darwin-trust-sync/package.nix { };
    in
    {
      security.pki.certificateFiles = certificates;

      environment.etc."ssl/cert.pem".source =
        trustSync.certPem config.environment.etc."ssl/certs/ca-certificates.crt".source;

      system.activationScripts.postActivation.text = ''
        ${lib.getExe trustSync.script} ${keychain} ${hostConfig.user} ${lib.concatStringsSep " " certificates}
      '';
    };
}
