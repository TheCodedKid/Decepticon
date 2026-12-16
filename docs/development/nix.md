# Developing with Nix

The repository's flake provides a development shell with the toolchains the
repository and CI use, so NixOS users (and Nix users on other Linux
distributions or macOS) do not need to install them globally.

| Tool | Version | Source of the pin |
| --- | --- | --- |
| Python | 3.13 | `.python-version` |
| uv | 0.13.14 | CI `setup-uv` version and pyproject `required-version` |
| Node.js | 24 | CI `setup-node` |
| Go | 1.25 | `clients/launcher/go.mod` |
| Rust | from `rust-toolchain.toml` (1.100, with rustfmt and Clippy) | `runtime/quantum-agent/rust-toolchain.toml` |

The shell also provides `make`, `git`, `gh`, `jq`, `curl`, `tmux` (used by
the sandbox kernel tests) and, on Linux, `flock` for `scripts/dev-rust.sh`.

Docker is **not** included. The Compose stack needs a running Docker daemon,
so `make dev`, `make cli-dev`, `make test` and the other Compose targets use
the host's Docker installation (on NixOS, `virtualisation.docker.enable`).

## Usage

Flakes must be enabled (`experimental-features = nix-command flakes`).

```bash
nix develop            # enter the shell from the repository root
uv sync --dev          # create .venv with the Nix-provided Python
make lint
make ci-test
make quality-cli
(cd clients/launcher && go test ./...)
scripts/dev-rust.sh test --locked --all-targets
```

The shell has no rustup. The Rust toolchain already comes from
`rust-toolchain.toml`, so omit the `+1.100` selector shown in
[Rust development builds](rust-builds.md); `cargo +1.100` fails without
rustup.

With [direnv](https://direnv.net/) and nix-direnv, you can load the shell
automatically. `.envrc` is not committed, so create it locally:

```bash
echo 'use flake' > .envrc
direnv allow
```

## How the shell is set up

- uv is told to use the Nix Python (`UV_PYTHON`,
  `UV_PYTHON_PREFERENCE=only-system`, `UV_PYTHON_DOWNLOADS=never`), because
  uv's downloaded interpreters do not run on NixOS.
- `GOTOOLCHAIN=local` keeps Go from downloading the toolchain named in
  `go.mod`.
- On Linux, `LD_LIBRARY_PATH` and `NIX_LD_LIBRARY_PATH` provide libstdc++ and
  zlib for native extensions in PyPI wheels and npm packages.

### NixOS: nix-ld

Some Python development dependencies ship prebuilt executables. For example,
basedpyright, used by `make lint`, bundles a Node.js binary. These run on
NixOS only with [nix-ld](https://github.com/nix-community/nix-ld) enabled:

```nix
programs.nix-ld.enable = true;
```

Other Linux distributions and macOS need nothing extra.

## Updating pins

- **Python, Node.js, Go:** `flake.nix` selects them in `overlays.default`.
  Update the `nixpkgs` revision for newer patch releases.
- **Rust:** edit `runtime/quantum-agent/rust-toolchain.toml`. If the new
  release is missing, update the `rust-overlay` revision in `flake.nix`.
- **uv:** edit `version` and the four hashes in `nix/pkgs/uv-bin.nix`. Use
  the SRI form of each release asset's published `.sha256`, for example
  `nix hash convert --hash-algo sha256 --to sri <hex>`.

After changing an input, run `nix flake lock` and commit `flake.lock`.
Run `nix flake check --all-systems` to evaluate every supported system, and
`nix fmt` to format the Nix files.
