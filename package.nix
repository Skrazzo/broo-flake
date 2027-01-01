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

    install -Dm755 broo $out/bin/broo

    # Upstream uses #!/bin/bash, which does not exist on NixOS.
    sed -i '1s|^#!.*|#!/usr/bin/env bash|' $out/bin/broo

    # broo calls its dependencies by bare name (mumble, mumble-server,
    # pactl, pw-loopback, ip, ...), so pin them onto PATH. The user's
    # own PATH is kept afterwards for everything else.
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
