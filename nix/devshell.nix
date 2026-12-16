# Decepticon development shell: `nix develop` from the repository root.
#
# Toolchain versions are chosen in flake.nix and passed in here. Docker is
# not included: the Compose stack needs a running daemon, so the host's
# Docker installation is used.
{
  lib,
  stdenv,
  mkShell,
  python,
  nodejs,
  go,
  rustToolchain,
  uv,
  gnumake,
  git,
  gh,
  jq,
  curl,
  tmux,
  util-linux,
  zlib,
}:

let
  # Shared libraries that prebuilt PyPI wheels and npm binaries expect from
  # a conventional Linux system (libstdc++, libgcc_s, libz).
  wheelLibs = [
    stdenv.cc.cc.lib
    zlib
  ];
in
mkShell {
  name = "decepticon-dev";

  packages = [
    python
    uv
    nodejs
    go
    rustToolchain
    gnumake
    git
    gh
    jq
    curl
    # The sandbox kernel tests drive a real tmux (preinstalled on CI runners).
    tmux
  ]
  # scripts/dev-rust.sh needs flock on Linux; macOS ships lockf.
  ++ lib.optional stdenv.hostPlatform.isLinux util-linux;

  env = {
    # Use the Nix-provided interpreter instead of uv's managed downloads,
    # which do not run on NixOS.
    UV_PYTHON = "${python}/bin/python3";
    UV_PYTHON_DOWNLOADS = "never";
    UV_PYTHON_PREFERENCE = "only-system";

    # Build the launcher with the Go selected in flake.nix rather than
    # fetching the toolchain named in go.mod.
    GOTOOLCHAIN = "local";
  }
  // lib.optionalAttrs stdenv.hostPlatform.isLinux {
    # Native extension modules in PyPI wheels are loaded by the Nix Python.
    LD_LIBRARY_PATH = lib.makeLibraryPath wheelLibs;
    # Prebuilt executables shipped inside wheels (for example basedpyright's
    # bundled Node.js) run through nix-ld on NixOS.
    NIX_LD_LIBRARY_PATH = lib.makeLibraryPath wheelLibs;
  };

  shellHook = ''
    echo "decepticon dev shell: python ${python.version}, uv ${uv.version}, node ${nodejs.version}, go ${go.version}, rust ${rustToolchain.version}"
  '';
}
