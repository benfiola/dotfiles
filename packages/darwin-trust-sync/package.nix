{
  stdenvNoCC,
  makeWrapper,
  python3,
  openssl,
  runCommand,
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

  # Strips OpenSSL's "trusted certificate" PEM format, which duplicate-
  # encodes some CAs and makes LibreSSL reject the whole bundle.
  certPem =
    source:
    runCommand "cert.pem" { } ''
      awk '
        /-----BEGIN TRUSTED CERTIFICATE-----/ { skip=1 }
        !skip { print }
        /-----END TRUSTED CERTIFICATE-----/ { skip=0; next }
      ' ${source} > $out
    '';
}
