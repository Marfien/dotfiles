{ pkgs, ... }:
let
  caBundle = pkgs.cacert.override {
    extraCertificateFiles = [
      ../../nixos/wsl-soptim/certs/SOPTIM_CA_2017.pem
      ../../nixos/wsl-soptim/certs/SOPTIM_interne_Anwendungen.pem
    ];
  };

  trustStore =
    pkgs.runCommand "soptim-cacerts"
      {
        nativeBuildInputs = [ pkgs.jre-generate-cacerts ];
      }
      ''
        jre-generate-cacerts ${pkgs.jdk25}/bin/keytool ${caBundle}/etc/ssl/certs/ca-bundle.crt
        install -Dm444 cacerts $out/cacerts
      '';
in
{
  programs.gradle.settings = {
    "systemProp.javax.net.ssl.trustStore" = "${trustStore}/cacerts";
    "systemProp.javax.net.ssl.trustStoreType" = "PKCS12";
    "systemProp.javax.net.ssl.trustStorePassword" = "changeit";
  };
}
