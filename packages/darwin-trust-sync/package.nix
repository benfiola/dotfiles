{
  stdenvNoCC,
  makeWrapper,
  python3,
  openssl,
  pkgs,
  lib,
}:

{
  script = stdenvNoCC.mkDerivation {
    pname = "darwin-trust-sync";
    version = "0";

    dontUnpack = true;
    nativeBuildInputs = [ makeWrapper ];

    meta.mainProgram = "darwin-trust-sync";

    installPhase = ''
      runHook preInstall
      mkdir -p $out/bin
      makeWrapper ${python3}/bin/python3 $out/bin/darwin-trust-sync \
        --add-flags ${./darwin-trust-sync.py} \
        --prefix PATH : ${openssl}/bin
      runHook postInstall
    '';
  };

  # Apple's own curl reads /etc/ssl/cert.pem as a static bundle instead of
  # consulting the Keychain. nixpkgs' cacert bundle duplicate-encodes some
  # CAs as both a plain certificate and an OpenSSL "trusted certificate" (an
  # auxiliary PEM format carrying extra trust metadata); LibreSSL treats
  # loading both forms of the same cert as a literal duplicate and fails
  # the whole bundle with "cert already in hash table". Strip the auxiliary
  # form before use.
  certPem =
    certificates:
    pkgs.runCommand "cert.pem" { } ''
      awk '
        /-----BEGIN TRUSTED CERTIFICATE-----/ { skip=1 }
        !skip { print }
        /-----END TRUSTED CERTIFICATE-----/ { skip=0; next }
      ' ${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt > base.pem
      cat base.pem ${lib.concatStringsSep " " certificates} > $out
    '';
}
