{
  darwin =
    {
      host,
      lib,
      pkgs,
      config,
      inputs,
      ...
    }:
    let
      hostConfig = host.config;

      customCasks = config.dotfiles.homebrew.customCasks;
      customCasksTap = pkgs.callPackage ../../packages/homebrew-tap/package.nix {
        casks = customCasks;
      };
    in
    {
      options.dotfiles.homebrew.customCasks = lib.mkOption {
        type = lib.types.attrsOf lib.types.path;
        default = { };
        description = "Custom casks (name -> path to a Cask ruby file) to install via a synthesized local tap.";
      };

      options.dotfiles.homebrew.taps = lib.mkOption {
        type = lib.types.attrsOf lib.types.package;
        default = { };
        description = "Taps (<user>/homebrew-<repo> -> tap source) pinned and installed by nix-homebrew. Homebrew never clones taps itself.";
      };

      config = lib.mkIf hostConfig.homebrew.enable {
        dotfiles.homebrew.taps = {
          "homebrew/homebrew-cask" = inputs.homebrew-cask;
          "${customCasksTap.tapName}" = customCasksTap;
        };

        nix-homebrew = {
          enable = true;
          user = hostConfig.user;
          mutableTaps = false;
          extraEnv.HOMEBREW_GIT = "/usr/bin/git";

          package = lib.mkIf (hostConfig.homebrew.repoUrl != null) (
            let
              src = fetchTree hostConfig.homebrew.repoUrl;
            in
            src
            // {
              name = "brew-${src.shortRev}";
              version = src.shortRev;
            }
          );

          taps = config.dotfiles.homebrew.taps;

          trust.taps = [ customCasksTap.tapTrustName ];
        };

        homebrew = {
          enable = true;
          onActivation = {
            autoUpdate = false;
            upgrade = true;
            cleanup = "zap";
          };
          taps = builtins.attrNames config.nix-homebrew.taps;
          casks = customCasksTap.caskNames;
        };
      };
    };
}
