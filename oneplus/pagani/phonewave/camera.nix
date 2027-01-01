{
  pkgs,
  lib,
  ...
}:

let
  source = import ./source.nix { inherit pkgs; };
in
{
  nixpkgs.overlays = [
    (final: prev: {
      libcamera = prev.libcamera.overrideAttrs (old: {
        postInstall = (old.postInstall or "") + ''
          install -Dm444 ${source}/devices/pagani/libcamera/imx906.yaml \
            $out/share/libcamera/ipa/softisp/imx906.yaml
        '';
      });
    })
  ];
}
