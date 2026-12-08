self:
{ config, lib, pkgs, ... }:

let
  cfg = config.programs.battery-health-center;
in
{
  options.programs.battery-health-center = {
    enable = lib.mkEnableOption "Battery Health Center (app, root helper, polkit action, charge-limit restore and schedule services)";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
      defaultText = lib.literalExpression "battery-health-center-nix.packages.\${system}.default";
      description = "The battery-health-center package to use.";
    };
  };

  config = lib.mkIf cfg.enable {
    # Also links share/polkit-1/actions into the system profile, where polkit reads it.
    environment.systemPackages = [ cfg.package ];
    security.polkit.enable = true;

    # Units come from the package; NixOS ignores their [Install] sections, so
    # enable them here. Both are no-ops until the app writes its config files
    # (/etc/battery-health-center.conf / .schedule, ConditionPathExists).
    systemd.packages = [ cfg.package ];
    systemd.services.battery-health-center-restore.wantedBy = [
      "multi-user.target"
      "suspend.target"
      "hibernate.target"
      "hybrid-sleep.target"
      "suspend-then-hibernate.target"
    ];
    systemd.paths.battery-health-center-scheduler.wantedBy = [ "multi-user.target" ];

    services.upower.enable = lib.mkDefault true;
  };
}
