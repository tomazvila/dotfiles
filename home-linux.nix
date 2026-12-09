# Standalone home-manager config for the homelab server (deploy@homelab).
# Apply with: home-manager switch --flake ~/dotfiles#deploy
{ pkgs, ... }: {
  imports = [
    ./common.nix
  ];

  home.username = "deploy";
  home.homeDirectory = "/home/deploy";

  # Server-only packages (the mac gets GUI apps from Homebrew instead)
  home.packages = [
    (import ./pkgs/antigravity-cli.nix { inherit pkgs; })
  ];

  # Server-specific SSH hosts (previously hand-managed in ~/.ssh/config):
  # read-only GitHub deploy key + Hetzner Storage Box for restic
  programs.ssh.matchBlocks = {
    "github.com" = {
      identityFile = "~/.ssh/github_homelab";
      identitiesOnly = true;
    };
    "mac" = {
      hostname = "10.8.0.3";
      user = "lilvilla";
      identityFile = "~/.ssh/id_ed25519_homelab";
      identitiesOnly = true;
    };
    "storagebox" = {
      hostname = "u641176.your-storagebox.de";
      user = "u641176";
      port = 23;
      identityFile = "~/.ssh/id_ed25519";
    };
    # Account-level GitHub access for dev clones (the plain github.com entry
    # stays pinned to the homelab repo's read-only deploy key):
    #   git clone git@github-dev:tomazvila/<repo>.git
    # `user = "git"` is not cosmetic: without it, an scp-style remote that
    # omits the user (github-dev:owner/repo.git) falls back to the *local*
    # username and GitHub rejects it as deploy@github.com. Setting it here
    # makes both remote spellings work.
    "github-dev" = {
      hostname = "github.com";
      user = "git";
      identityFile = "~/.ssh/id_ed25519";
      identitiesOnly = true;
    };
  };

  # Standalone home-manager manages itself (provides the `home-manager` command)
  programs.home-manager.enable = true;
}
