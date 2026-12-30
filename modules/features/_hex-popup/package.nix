# The Hyprland plugin in plugin.cpp. A plugin only loads in the exact Hyprland
# it was built against, so it borrows hyprmasq's compiler and libraries.
{hyprmasq}:
hyprmasq.stdenv.mkDerivation {
  pname = "hex-popup";
  version = "1";
  src = ./plugin.cpp;
  dontUnpack = true;
  inherit (hyprmasq) buildInputs nativeBuildInputs;
  buildPhase = ''
    $CXX -std=c++2b -O2 -shared -fPIC -fno-gnu-unique -Wall -Wextra -DWLR_USE_UNSTABLE \
      $(pkg-config --cflags hyprland libdrm pixman-1) $src -o hex-popup.so
  '';
  installPhase = ''
    install -Dm755 hex-popup.so $out/lib/hex-popup.so
  '';
}
