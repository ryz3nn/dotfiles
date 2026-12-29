{ pkgs, inputs, ... }:
{
  home.username = "derek";
  home.homeDirectory = "/home/derek";
  programs.home-manager.enable = true;
  home.stateVersion = "26.11";

  home.packages = with pkgs; [
    # Core CLI & Dev tools
    btop
    fastfetch
    ripgrep
    fd
    fzf
    vim-full
    neovim
    tmux
    stow
    tree
    jq
    ncdu
    unzip
    p7zip
    yazi
    gh
    glow
    python3Minimal 

    inputs.antigravity-nix.packages.${pkgs.stdenv.hostPlatform.system}.google-antigravity-cli
  ];

  programs.git = {
    enable = true;
    settings = {
      user.name = "ryz3nn-wsl";
      user.email = "cklove2211@gmail.com";
      credential.helper = "store";
    };
  };
}
