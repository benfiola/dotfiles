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
    { host, lib, pkgs, ... }:
    let
      hostConfig = host.config;
      certificates = lib.optionals hostConfig.trust.enable hostConfig.trust.certificates;
      keychain = "/Library/Keychains/dotfiles-trust.keychain-db";
      trustSync = pkgs.callPackage ../../packages/darwin-trust-sync/package.nix { };
    in
    {
      security.pki.certificateFiles = certificates;

      environment.etc."ssl/cert.pem".source = trustSync.certPem certificates;

      # Always runs (even with an empty certificate list) so that disabling
      # trust or removing a certificate tears down the keychain/search-list
      # entry it created, rather than leaving it behind.
      system.activationScripts.postActivation.text = ''
        ${lib.getExe trustSync.script} ${keychain} ${hostConfig.user} ${lib.concatStringsSep " " certificates}
      '';
    };
}
