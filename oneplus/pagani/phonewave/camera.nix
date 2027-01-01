{
  pkgs,
  ...
}:

let
  source = import ./source.nix { inherit pkgs; };
in
{
  # libcamera softisp tuning: installed to the sysconf search path
  # (etc/libcamera/ipa/softisp/), which libcamera searches before its
  # bundled share/libcamera/ipa tuning files. No libcamera rebuild needed
  # when tuning changes.
  environment.etc."libcamera/ipa/softisp/imx906.yaml".source =
    "${source}/devices/pagani/libcamera/imx906.yaml";
}
