mkConfig:
let
  gitFiolaKey = ./git.fiola.dev-localkey.age;
  gitGithubKey = ./github.com-localkey.age;
in
mkConfig {
  system = "aarch64-darwin";
  platform = "darwin";

  docker.colima = {
    cpu = 4;
    memory = 16;
    disk = 200;
  };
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
    ./wireguard-personal.conf.age
  ];
}
