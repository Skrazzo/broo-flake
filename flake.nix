{
  description = "Broo: connect your phone as a microphone wirelessly (Mumble + PipeWire/PulseAudio)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;

      # The broo script is platform-independent; only its runtime
      # dependencies (mumble, murmur, pipewire, ...) restrict this.
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = lib.genAttrs systems;

      pkgsFor = system: import nixpkgs { inherit system; };
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
          broo = pkgs.callPackage ./package.nix { };
        in
        {
          inherit broo;
          default = broo;
        }
      );

      apps = forAllSystems (
        system:
        let
          brooPkg = self.packages.${system}.default;
          brooApp = {
            type = "app";
            program = "${brooPkg}/bin/broo";
            meta.description = brooPkg.meta.description;
          };
        in
        {
          broo = brooApp;
          default = brooApp;
        }
      );

      formatter = forAllSystems (system: (pkgsFor system).nixfmt);

      # For the one-time interactive ./setup_broo run, which is not
      # packaged: `nix develop .# --command ./setup_broo`
      devShells = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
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
            ];
            shellHook = ''
              echo "broo devShell: run ./setup_broo for the one-time interactive setup"
            '';
          };
        }
      );
    };
}
