# nix/desktop.nix — the opt-in desktop, SYSTEM side. The other half is
# `./bootstrap.sh --desktop`, which links the configs from core/linux-desktop/.
#
#     imports = [
#       /home/you/dotfiles-NixOS/nix/nixos.nix
#       /home/you/dotfiles-NixOS/nix/desktop.nix
#     ];
#
#     $ sudo nixos-rebuild switch && ./bootstrap.sh --desktop && sudo passwd "$USER"
#
# On the other distros the bootstrap installs these and starts xrdp. Here that is system
# state, so it is declared: i3 + the bar, the fonts, xrdp and TCP 3389.
{ pkgs, ... }:

{
  # xrdp starts its own X server, so services.xserver (and a login screen) stays off.
  services.xrdp = {
    enable = true;
    openFirewall = true; # 3389/tcp: the desktop is only useful if you can reach it
    # The link bootstrap.sh makes. Without it, plain i3 still beats a session that closes.
    defaultWindowManager = "if [ -x \"\\$HOME/.xsession\" ]; then exec \"\\$HOME/.xsession\"; else exec i3; fi";
  };

  # i3lock cannot check a password, so could never unlock, without a PAM service.
  security.pam.services.i3lock.enable = true;

  # Software OpenGL for Alacritty: an RDP session has no GPU.
  hardware.graphics.enable = true;

  # the bar's font, and the terminal's
  fonts.packages = with pkgs.nerd-fonts; [ caskaydia-cove jetbrains-mono ];

  # Where xfce4-panel, the menu bar at the top edge, reads its settings.
  programs.xfconf.enable = true;

  # The wallpaper below, where core/linux-desktop/i3/display-setup looks for it.
  environment.pathsToLink = [ "/share/backgrounds" ];

  environment.systemPackages = with pkgs; [
    i3 i3lock xss-lock polybar picom alacritty rofi feh
    fontconfig procps jq mesa-demos # mesa-demos has glxinfo
    # nixpkgs moved the Xfce packages to the top level after 25.11; take either place.
    (pkgs.xfce4-panel or pkgs.xfce.xfce4-panel) (pkgs.garcon or pkgs.xfce.garcon) xdotool
    nixos-artwork.wallpapers.simple-blue
    xorg.xrdb xorg.xsetroot xorg.xrandr xorg.xev xorg.xdpyinfo xorg.xprop
  ];
}
