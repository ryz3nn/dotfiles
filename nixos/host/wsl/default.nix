{ pkgs, ... }:
{
  imports = [
    ../../modules/cron.nix
  ];

  wsl = {
    enable = true;
    defaultUser = "derek";
  };

  networking.hostName = "wsl";
  system.stateVersion = "26.11";

  time.timeZone = "Asia/Ho_Chi_Minh";
  i18n.defaultLocale = "en_US.UTF-8";

  users.users.derek.shell = pkgs.zsh;

  programs.zsh.enable = true;
  programs.git.enable = true;

  # Allow running dynamically linked prebuilt dev binaries
  programs.nix-ld.enable = true;

  nixpkgs.config.allowUnfree = true;

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    auto-optimise-store = true;
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };

  environment.systemPackages = with pkgs; [
    curl
    wget
    htop
    nix-search-cli
  ];
}
