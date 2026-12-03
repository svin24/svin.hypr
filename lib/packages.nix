# Package sets shared by the NixOS and Home Manager modules, so the two
# sides can't drift apart.
pkgs: {
  # CLI helpers hyprland.lua and the helper scripts call.
  tools = with pkgs; [
    jq
    python3
    libnotify
    kdePackages.kconfig # kwriteconfig6, used by the activation steps
    hyprshot
    satty
    grim
    slurp
    wl-clipboard
    brightnessctl
    playerctl
    xdg-user-dirs
  ];

  fonts = with pkgs; [
    font-awesome
    jetbrains-mono
  ];
}
