# battery-health-center-nix

Nix flake for [Battery Health Center](https://github.com/arios4k/battery-health-center)
(GTK4/libadwaita battery health, charge limits, charging schedule, per-app energy use).
Upstream ships .deb / COPR / Snap only; this packages it for NixOS.

## Add to a machine

In the machine's flake:

```nix
inputs.battery-health-center.url = "git+https://github.com/connor-dobbins/battery-health-center-nix";
inputs.battery-health-center.inputs.nixpkgs.follows = "nixpkgs";
```

Then in that host's `modules = [ ... ]`:

```nix
inputs.battery-health-center.nixosModules.default
{ programs.battery-health-center.enable = true; }
```

Rebuild. The app appears as **Battery Health Center**.

The repo is **private**, so use `git+https://` (git's credential helper, e.g. `gh auth git-credential`,
authenticates). `github:` 404s unless nix has `access-tokens` set. In connor's fleet, root on the
laptops (`sudo nixos-rebuild`) has no GitHub creds and gets the locked source from vigilance's
harmonia cache instead, so vigilance must build first (the normal update order).

Just the package (no services/polkit, so charge limits won't work):
`nix run git+https://github.com/connor-dobbins/battery-health-center-nix`

## What the module turns on

| Piece | Purpose |
|---|---|
| `battery-health-center` in systemPackages | the app + .desktop + icon + translations |
| polkit action `io.github.BatteryHealthCenter.helper` | lets the app run `libexec/.../bhc-helper` as root via pkexec (password prompt) |
| `battery-health-center-restore.service` | re-applies the saved charge limit at boot and after sleep (no-op until `/etc/battery-health-center.conf` exists) |
| `battery-health-center-scheduler.path` → `.service` | charging schedule daemon; starts only once `/etc/battery-health-center.schedule` exists |
| `services.upower` (mkDefault) | battery data source |

Charge limits need the kernel to expose `charge_control_*_threshold` (or `charge_types`)
under `/sys/class/power_supply/BAT*`. Check with `ls /sys/class/power_supply/BAT0 | grep charge`.
Don't also run TLP / other tools that set thresholds, or they will fight.

## NixOS patches (package.nix)

- Helper path: upstream hard-codes `/usr{,/local}/libexec/...` in the app, the polkit policy and
  the units. All three are rewritten to the store path (pkexec only runs the exact policy path).
- Only the GUI is wrapped by `wrapGAppsHook4`; the root helper stays a plain ELF, not a wrapper script.
- Autostart entry: upstream writes `Exec=<current_exe>`, which on NixOS is the unwrapped store
  binary and dies after upgrade + GC. Patched to `Exec="battery-health-center"` (PATH).

All patches use `--replace-fail`, so an upstream change breaks the build loudly instead of silently.

## Update upstream

Bump the tag in `flake.nix` (`github:arios4k/battery-health-center/vX.Y.Z`), then
`nix flake update battery-health-center-src && nix build`.
