{ ... }:
{
  services.displayManager.ly = {
    enable = true;

    # Niri is Wayland-only, so drop ly's X11 session support to keep it light.
    x11Support = false;

    settings = {
      # Mask typed password characters with `*`.
      asterisk = "*";
    };
  };
}
