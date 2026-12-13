mkConfig:
let
  gitFiolaKey = ./git.fiola.dev-localkey.age;
  gitGithubKey = ./github.com-localkey.age;
in
mkConfig {
  system = "x86_64-linux";
  platform = "nixos";
  profile = "graphical";

  git.identities."git.fiola.dev-localkey" = {
    name = "Ben Fiola";
    email = "me@benfiola.com";
    signingKey = gitFiolaKey;
  };
  git.identities."github.com-localkey" = {
    name = "Ben Fiola";
    email = "me@benfiola.com";
    signingKey = gitGithubKey;
  };
  nvidia.enable = true;
  ssh.hosts."git.fiola.dev-localkey" = {
    key = gitFiolaKey;
    hostname = "git.fiola.dev";
  };
  ssh.hosts."github.com-localkey" = {
    key = gitGithubKey;
    hostname = "github.com";
  };
  wireguard.tunnels = [
    ./wireguard-infrastructure.conf.age
    ./wireguard-management.conf.age
  ];
}
