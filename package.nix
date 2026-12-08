{ lib
, rustPlatform
, src
, pkg-config
, wrapGAppsHook4
, gettext
, gtk4
, libadwaita
}:

let
  cargoToml = lib.importTOML "${src}/Cargo.toml";
in
rustPlatform.buildRustPackage {
  pname = "battery-health-center";
  inherit (cargoToml.package) version;
  inherit src;

  cargoLock.lockFile = "${src}/Cargo.lock";

  nativeBuildInputs = [ pkg-config wrapGAppsHook4 gettext ];
  buildInputs = [ gtk4 libadwaita ];

  # Upstream hard-codes /usr{,/local}/libexec for the root helper. pkexec only
  # runs the exact path named in the polkit policy, so the app, the policy and
  # the systemd units must all agree on the store path.
  # Wrap only the GUI. The hook would otherwise also wrap libexec/bhc-helper,
  # turning the binary pkexec runs as root into a shell script.
  dontWrapGApps = true;
  preFixup = ''
    wrapProgram $out/bin/battery-health-center "''${gappsWrapperArgs[@]}"
  '';

  postPatch = ''
    # The login autostart entry would record current_exe(), i.e. the unwrapped
    # /nix/store/<hash>/bin/.battery-health-center-wrapped: no GTK env, and a
    # dead path after the next upgrade + GC. Use the PATH name, as the snap does.
    substituteInPlace src/system.rs \
      --replace-fail \
        'if in_snap() { PathBuf::from("battery-health-center") } else { std::env::current_exe()? }' \
        'PathBuf::from("battery-health-center")'
    substituteInPlace src/system.rs \
      --replace-fail '"/usr/libexec/battery-health-center/bhc-helper"' \
                     "\"$out/libexec/battery-health-center/bhc-helper\""
    substituteInPlace \
      data/io.github.BatteryHealthCenter.policy \
      data/battery-health-center-restore.service \
      data/battery-health-center-scheduler.service \
      --replace-fail /usr/local/libexec/battery-health-center $out/libexec/battery-health-center
  '';

  postInstall = ''
    install -Dm755 $out/bin/bhc-helper -t $out/libexec/battery-health-center
    rm $out/bin/bhc-helper

    install -Dm644 data/io.github.BatteryHealthCenter.policy -t $out/share/polkit-1/actions
    install -Dm644 data/io.github.BatteryHealthCenter.desktop -t $out/share/applications
    install -Dm644 data/io.github.BatteryHealthCenter.metainfo.xml -t $out/share/metainfo
    install -Dm644 data/icons/hicolor/scalable/apps/io.github.BatteryHealthCenter.svg \
      -t $out/share/icons/hicolor/scalable/apps
    install -Dm644 data/deb/battery-health-center.1 -t $out/share/man/man1
    install -Dm644 \
      data/battery-health-center-restore.service \
      data/battery-health-center-scheduler.service \
      data/battery-health-center-scheduler.path \
      -t $out/lib/systemd/system

    sh scripts/build-locale.sh $out/share/locale
  '';

  meta = {
    description = "Laptop battery health, charge limits, charging schedule and energy usage (GTK4/libadwaita)";
    homepage = "https://github.com/arios4k/battery-health-center";
    license = lib.licenses.gpl3Plus;
    mainProgram = "battery-health-center";
    platforms = lib.platforms.linux;
  };
}
