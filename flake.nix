{
  # Nix development environment for the Decepticon monorepo.
  #
  # This file only pins inputs and selects toolchain versions. The shell
  # itself lives in nix/devshell.nix and extra packages in nix/pkgs/, both
  # loaded through callPackage. See docs/development/nix.md.

  description = "Decepticon development environment";

  inputs = {
    # nixos-26.05, pinned by revision. It carries Go 1.25 (matching
    # clients/launcher/go.mod), Node.js 24 (CI) and Python 3.13
    # (.python-version).
    nixpkgs.url = "https://github.com/NixOS/nixpkgs/archive/30b364446a7aa3aeffd1995c318a599063e6d541.tar.gz";

    flake-utils.url = "github:numtide/flake-utils/cd489559845d81f673a12885576016c65cbe9363";

    # nixpkgs trails the Rust MSRV (1.100); rust-overlay provides the exact
    # toolchain named in runtime/quantum-agent/rust-toolchain.toml.
    rust-overlay = {
      url = "github:oxalica/rust-overlay/e26da0b6ef2c5113ebfbfb137d1df67d9804a19b";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      rust-overlay,
    }:
    {
      overlays.default = final: prev: {
        # uv must match CI (`version: "0.13.14"` in .github/workflows/ci.yml)
        # and pyproject's `required-version`; nixpkgs lags behind it.
        decepticon-uv = final.callPackage ./nix/pkgs/uv-bin.nix { };

        decepticon-dev-shell = final.callPackage ./nix/devshell.nix {
          # Toolchain choices. Change a version here, not in nix/devshell.nix.
          python = final.python313;
          nodejs = final.nodejs_24;
          go = final.go_1_25;
          rustToolchain = final.rust-bin.fromRustupToolchainFile ./runtime/quantum-agent/rust-toolchain.toml;
          uv = final.decepticon-uv;
        };
      };
    }
    //
      flake-utils.lib.eachSystem
        [
          "x86_64-linux"
          "aarch64-linux"
          "x86_64-darwin"
          "aarch64-darwin"
        ]
        (
          system:
          let
            pkgs = import nixpkgs {
              inherit system;
              overlays = [
                rust-overlay.overlays.default
                self.overlays.default
              ];
            };
          in
          {
            packages.uv = pkgs.decepticon-uv;
            devShells.default = pkgs.decepticon-dev-shell;
            formatter = pkgs.nixfmt;
          }
        );
}
