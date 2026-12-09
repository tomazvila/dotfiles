# Antigravity CLI (`agy`): Google's terminal (TUI) agent client.
# The pinned nixpkgs does not have it (nixpkgs-unstable has `antigravity-cli`).
# This file copies that derivation and its release URL and hash. To update,
# copy `sources.json` from pkgs/by-name/an/antigravity-cli in nixpkgs.
{ pkgs }:
let
  version = "1.5.21";
  buildId = "5949881047711744";
  base = "https://storage.googleapis.com/antigravity-public/antigravity-cli/${version}-${buildId}";

  artifacts = {
    x86_64-linux = {
      url = "${base}/linux-x64/cli_linux_x64.tar.gz";
      hash = "sha512-+z9OTFXK9pj6htV8GOzyANDc/mdxh0AeF1VJD/WvUi+GTygbZqckeohRvo8MnX/2p+GUJ0exbfXlCFbfB4p4RA==";
    };
    aarch64-darwin = {
      url = "${base}/darwin-arm/cli_mac_arm64.tar.gz";
      hash = "sha512-8XPkG35vWXs4JcQUAft6GcPEe/s1HpxRJvLuaQnIPMuFo4Ymm4O9/WDBmm7Xnqjb+DKyhriDTaYmLCQGJ1No5w==";
    };
  };

  system = pkgs.stdenv.hostPlatform.system;
  artifact = artifacts.${system} or (throw "antigravity-cli: unsupported system ${system}");
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "antigravity-cli";
  inherit version;

  src = pkgs.fetchurl artifact;

  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;

  nativeBuildInputs = pkgs.lib.optionals pkgs.stdenv.hostPlatform.isElf [ pkgs.autoPatchelfHook ];

  installPhase = ''
    runHook preInstall
    install -Dm755 antigravity $out/bin/agy
    runHook postInstall
  '';

  meta = {
    description = "Google's terminal (TUI) agent client for Antigravity";
    homepage = "https://antigravity.google";
    license = pkgs.lib.licenses.unfree;
    mainProgram = "agy";
    platforms = builtins.attrNames artifacts;
  };
}
