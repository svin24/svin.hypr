# Ly display manager with the svin theme: palette from lib/colors.nix and the
# "blackhole" .dur animation. Imported by nixos.nix; opt in with
# svin.hypr.ly.enable. With svin.hypr.enable it also defaults to the Hyprland
# uwsm session and unlocks KWallet at login. Alone it only themes Ly.
{
  config,
  lib,
  ...
}:
let
  cfg = config.svin.hypr;
  colors = import ../lib/colors.nix { inherit lib; };
  durFile = "ly/blackhole-smooth-240x67.dur";
in
{
  options.svin.hypr.ly.enable =
    lib.mkEnableOption "the Ly display manager with the svin theme and blackhole animation";

  config = lib.mkIf cfg.ly.enable {
    services.displayManager = {
      defaultSession = lib.mkIf cfg.enable (lib.mkDefault "hyprland-uwsm");
      ly = {
        enable = true;
        settings = {
          animation = "dur_file";
          dur_file_path = "/etc/${durFile}";
          dur_offset_alignment = "center";
          dur_x_offset = 0;
          dur_y_offset = 0;
          # 256-color .dur files require truecolor. Colors are 0xSSRRGGBB
          # from colors.nix (must be strings so the INI keeps the 0x prefix).
          full_color = true;
          inherit (colors.lySettings)
            bg
            fg
            border_fg
            error_bg
            error_fg
            cmatrix_fg
            cmatrix_head_col
            colormix_col1
            colormix_col2
            colormix_col3
            doom_top_color
            doom_middle_color
            doom_bottom_color
            gameoflife_fg
            ;
        };
      };
    };

    environment.etc.${durFile}.source = ../files/ly/blackhole-smooth-240x67.dur;

    svin.hypr.kwallet.pamServices = lib.mkIf cfg.enable [ "ly" ];
  };
}
