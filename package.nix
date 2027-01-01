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

    # broo and setup_broo call their dependencies by bare name
    # (mumble, mumble-server, pactl, pw-loopback, ip, ...), so pin
    # them onto PATH. The user's own PATH is kept afterwards.
    wrapProgram $out/bin/broo \
      --prefix PATH : ${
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
        ]
      }

    # BROO_SKIP_COPY: broo is already installed by this package, so
    # setup must not copy it to ~/.local/bin (test against $out/bin).
    wrapProgram $out/bin/setup_broo \
      --set BROO_SKIP_COPY 1 \
      --prefix PATH : ${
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
        ]
      }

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
