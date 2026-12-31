{
  pkgs,
  ...
}:

{
  # V4L2/media pipeline inspection and raw capture bring-up tools
  # (media-ctl, v4l2-ctl); the camera service itself comes later.
  environment.systemPackages = [
    pkgs.v4l-utils
  ];
}
