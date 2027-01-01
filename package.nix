{
  lib,
  stdenv,
  makeWrapper,
  alsa-utils,
  coreutils,
  gawk,
  gnugrep,
  gnused,
  iproute2,
  mumble,
  murmur,
  pipewire,
  procps,
  pulseaudio,
  python3,
}:

stdenv.mkDerivation {
  pname = "broo";
  version = "0.1.0";

  # The script under test is tracked in this same repository.
  src = ./.;

  nativeBuildInputs = [ makeWrapper ];

  dontBuild = true;

  installPhase = ''
        runHook preInstall

        # setup_broo ships alongside broo: broo's first run execs it when
        # no murmur.ini exists yet (see ensure_setup in the broo script).
        install -Dm755 broo $out/bin/broo
        install -Dm755 setup_broo $out/bin/setup_broo

        # Upstream uses #!/bin/bash, which does not exist on NixOS.
        sed -i '1s|^#!.*|#!/usr/bin/env bash|' $out/bin/broo $out/bin/setup_broo

        # Shim for mumble, placed first on broo's PATH: force the
        # PulseAudio audio backend in the shared client profile before
        # launching. Mumble's auto-selected PipeWire backend dies with
        # SIGKILL right after audio init on some systems (WirePlumber
        # link failure); PulseAudio talks to the same PipeWire-Pulse
        # server and is stable. Only broo/setup launches are affected.
        mkdir -p $out/libexec
        cat > $out/libexec/mumble <<'SHIM_EOF'
    #!/usr/bin/env bash
    cfg="$HOME/.config/Mumble/Mumble/mumble_settings.json"
    if [ -n "$XDG_CONFIG_HOME" ]; then
      cfg="$XDG_CONFIG_HOME/Mumble/Mumble/mumble_settings.json"
    fi
    mkdir -p "$(dirname "$cfg")"
    python3 - "$cfg" <<'PYEOF'
    import json, os, sys
    p = sys.argv[1]
    try:
        with open(p) as f:
            d = json.load(f)
    except Exception:
        d = {}
    d.setdefault("settings_version", 1)
    audio = d.setdefault("audio", {})
    audio["input_system"] = "PulseAudio"
    audio["output_system"] = "PulseAudio"
    tmp = p + ".tmp"
    with open(tmp, "w") as f:
        json.dump(d, f, indent=4)
    os.replace(tmp, p)
    PYEOF
    exec @MUMBLE_BIN@ "$@"
    SHIM_EOF
        sed -i "s|@MUMBLE_BIN@|${mumble}/bin/mumble|" $out/libexec/mumble
        chmod +x $out/libexec/mumble

        # broo and setup_broo call their dependencies by bare name
        # (mumble, mumble-server, pactl, pw-loopback, ip, ...), so pin
        # them onto PATH. The user's own PATH is kept afterwards.
        wrapProgram $out/bin/broo \
          --prefix PATH : "$out/libexec:${
            lib.makeBinPath [
              mumble
              murmur
              pulseaudio
              pipewire
              iproute2
              alsa-utils
              coreutils
              gawk
              gnugrep
              gnused
              procps
              python3
            ]
          }"

        # BROO_SKIP_COPY: broo is already installed by this package, so
        # setup must not copy it to ~/.local/bin (test against $out/bin).
        wrapProgram $out/bin/setup_broo \
          --set BROO_SKIP_COPY 1 \
          --prefix PATH : "$out/libexec:${
            lib.makeBinPath [
              mumble
              murmur
              pulseaudio
              pipewire
              iproute2
              alsa-utils
              coreutils
              gawk
              gnugrep
              gnused
              procps
              python3
            ]
          }"

        runHook postInstall
  '';

  meta = {
    description = "Connect your phone as microphone wirelessly (Mumble server + client, PipeWire/PulseAudio)";
    homepage = "https://github.com/Skrazzo/broo-flake";
    license = lib.licenses.agpl3Only;
    mainProgram = "broo";
    platforms = lib.platforms.linux;
  };
}
