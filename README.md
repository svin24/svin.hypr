# svin.hypr

My Hyprland desktop as a flake: Hyprland (Lua config) with Noctalia, kitty, uwsm,
KWallet, Dolphin and the KDE portal, themed with the Dwm palette in
`lib/colors.nix`. Two modules, plus an optional Ly theme:

| Output | What it does |
| --- | --- |
| `homeModules.default` | User config: `hyprland.lua`, Noctalia config and palette, kitty, helper scripts, GTK/Qt theme. |
| `nixosModules.default` | System side: Hyprland + uwsm, Noctalia, portals, KDE bits, KWallet PAM. Optional Ly theme and Home Manager wiring. |

Needs a nixpkgs and home-manager new enough to have `programs.noctalia` and a
Hyprland with the Lua API (nixos-unstable). No extra inputs.

## NixOS

```nix
{
  inputs.svin-hypr.url = "github:svin24/svin.hypr"; # or path:/home/john/dev/svin.hypr
  inputs.svin-hypr.inputs.nixpkgs.follows = "nixpkgs";

  # in your nixosSystem modules:
  #   svin-hypr.nixosModules.default
  #   home-manager.nixosModules.default
}
```

```nix
svin.hypr = {
  enable = true;
  ly.enable = true;           # optional: Ly with the svin theme + blackhole animation
  homeManager.enable = true;  # optional: adds homeModules.default to every HM user
};

home-manager.users.john.svin.hypr.monitors = [
  { output = "DP-1"; mode = "2560x1440@144"; position = "0x0"; scale = 1; }
];
```

Without `homeManager.enable`, add `svin-hypr.homeModules.default` to the user's
Home Manager modules and set `svin.hypr.enable = true` there.

Ly can also be used alone (`svin.hypr.ly.enable = true` without
`svin.hypr.enable`): it only themes Ly. With both, the default session is
`hyprland-uwsm` and Ly unlocks KWallet at login.

## Home Manager only (Fedora, other distros)

```nix
home-manager.lib.homeManagerConfiguration {
  modules = [
    svin-hypr.homeModules.default
    {
      svin.hypr.enable = true;
      svin.hypr.nonNixOS.enable = true;
    }
  ];
}
```

`nonNixOS` makes the module write config only. Hyprland, uwsm, Noctalia, kitty,
KWallet PAM and the Qt plugins must come from the distro (Nix's copies can't
use the system PAM stack, so Noctalia's lock screen would not unlock). The
first switch prints the package list (`svin.hypr.nonNixOS.systemPackages`,
Fedora names by default). Session env goes to `~/.config/uwsm/env` only, so a
Plasma login is untouched.

`scripts/noctalia-greeter.sh` switches Fedora's login screen to Noctalia
Greeter (greetd, from the `lionheartp/Hyprland` COPR) and defaults the session
to "Hyprland (uwsm-managed)". `--revert` restores the previous display
manager. It does not restart the running session, and it needs root.

## Options (Home Manager)

| Option | Default | |
| --- | --- | --- |
| `svin.hypr.enable` | `false` | |
| `svin.hypr.nonNixOS.enable` | `false` | Config only, binaries from the distro. |
| `svin.hypr.theming.enable` | `!nonNixOS` | GTK theme `Dwm`, KDE Qt platform theme, Breeze cursor, selected via `uwsm/env`. |
| `svin.hypr.monitors` | one `eDP-1` entry | One `hl.monitor` line each. `desc:<name>` works. The k-th monitor owns workspaces `(k-1)*10+1..9`. |
| `svin.hypr.wallpaperDirectory` | `~/Pictures/Wallpapers` | |
| `svin.hypr.extraLua` | `""` | Appended to `hyprland.lua`. |

NixOS: `svin.hypr.enable`, `svin.hypr.ly.enable`, `svin.hypr.homeManager.enable`,
`svin.hypr.kwallet.pamServices` (PAM services that unlock KWallet).

## Notes

- `~/.config/noctalia/config.toml` is copied (writable), not symlinked, and
  overwritten on each switch. Noctalia's templates and the helper scripts edit it
  in place.
- Per-device rules in `files/hypr/hyprland.lua` (Wacom, ELAN stylus) are
  machine-specific; edit or move them to `extraLua`.
- `nix flake check` builds both Home Manager variants and evaluates a NixOS
  system with Ly and the Home Manager wiring on.
