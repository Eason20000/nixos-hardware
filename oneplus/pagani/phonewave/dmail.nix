{
  lib,
  pkgs,
  source,
}:

let
  src = "${source}/services/modem/dmail";
in
pkgs.rustPlatform.buildRustPackage {
  pname = "dmail";
  version = "0.1.0";

  inherit src;

  cargoLock.lockFile = "${src}/Cargo.lock";

  buildInputs = [ pkgs.sqlite ];

  postPatch = ''
    substituteInPlace src/apn.rs \
      --replace-fail \
        '"/usr/share/mobile-broadband-provider-info/serviceproviders.xml"' \
        '"${pkgs.mobile-broadband-provider-info}/share/mobile-broadband-provider-info/serviceproviders.xml"'
  '';

  postInstall = ''
    install -Dm644 ${src}/LICENSE "$out/share/licenses/dmail/LICENSE"
    install -Dm644 ${src}/packaging/org.dmail.conf \
      "$out/share/dbus-1/system.d/org.dmail.conf"
  '';

  meta = {
    description = "Phonewave modem service over QMI/QRTR (dmail)";
    homepage = "https://github.com/denialwm/phonewave";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "dmail";
  };
}
