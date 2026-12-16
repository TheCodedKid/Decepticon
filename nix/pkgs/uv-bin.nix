# uv, from Astral's official static release binaries.
#
# Pinned to the exact version CI installs. The Linux builds are static musl
# executables and need no patching on NixOS. To update, change `version` and
# replace each hash with the SRI form of the release's `<asset>.sha256`.
{
  lib,
  stdenvNoCC,
  fetchurl,
}:

let
  version = "0.13.14";

  assets = {
    x86_64-linux = {
      target = "x86_64-unknown-linux-musl";
      hash = "sha256-nWQ7nXGV23dJlvnR6vajyp4KSN3tIVcgFMwLJO9VHCY=";
    };
    aarch64-linux = {
      target = "aarch64-unknown-linux-musl";
      hash = "sha256-GrPxWqmri7hW3Bg+3SNI5OD27CZzPYnj69HeT0YRxm8=";
    };
    x86_64-darwin = {
      target = "x86_64-apple-darwin";
      hash = "sha256-bQcIRaoxxnM8webhkA/7u/uq1gaaWlKmzl90XxecnDs=";
    };
    aarch64-darwin = {
      target = "aarch64-apple-darwin";
      hash = "sha256-aY2qsIkIkduASFtvQAwZUrMixlHwoqAhPOkz2pHmo2g=";
    };
  };

  system = stdenvNoCC.hostPlatform.system;
  asset = assets.${system} or (throw "decepticon uv: unsupported system ${system}");
in
stdenvNoCC.mkDerivation {
  pname = "uv";
  inherit version;

  src = fetchurl {
    url = "https://github.com/astral-sh/uv/releases/download/${version}/uv-${asset.target}.tar.gz";
    inherit (asset) hash;
  };

  sourceRoot = "uv-${asset.target}";

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 uv uvx -t $out/bin
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    $out/bin/uv --version | grep -F ${version}
  '';

  meta = {
    description = "Python package and project manager (official release binary)";
    homepage = "https://github.com/astral-sh/uv";
    license = with lib.licenses; [
      asl20
      mit
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = builtins.attrNames assets;
    mainProgram = "uv";
  };
}
