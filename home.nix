{
  dotfilesCli,
  herdrPackage,
  marpTerminal,
  pkgsUnstable,
  ...
}:

let
  spotifyPlayer =
    (pkgsUnstable.spotify-player.override {
      # The full Darwin feature set makes cctools ld abort while linking 0.24.0.
      # Keep the TUI, OAuth, Spotify Connect, cover image, and CoreAudio streaming features.
      withDaemon = false;
      withFuzzy = false;
      withImage = true;
      withMediaControl = false;
      withNotify = false;
      withSixel = false;
    }).overrideAttrs
      (old: {
        patches = (old.patches or [ ]) ++ [
          ./patches/spotify-player-preserve-web-api-token.patch
          ./patches/spotify-player-force-kitty-in-herdr.patch
        ];
        postPatch = (old.postPatch or "") + ''
          patch -d "$cargoDepsCopy/source-registry-0/rspotify-0.15.3" -p1 \
            < ${./patches/rspotify-preserve-refresh-token.patch}
        '';
      });
in
{
  imports = [ ./shell.nix ];

  home = {
    username = "apple";
    homeDirectory = "/Users/apple";
    stateVersion = "26.05";

    packages = with pkgsUnstable; [
      dotfilesCli
      gh
      ghq
      jq
      lazygit
      marpTerminal
      neovim
      bash-language-server
      delve
      fd
      gofumpt
      golangci-lint
      gomodifytags
      gopls
      gotools
      impl
      lua-language-server
      nil
      nixfmt
      prettier
      pyright
      ripgrep
      ruff
      shellcheck
      shfmt
      stylua
      taplo
      typescript-language-server
      vscode-langservers-extracted
      vue-language-server
      yaml-language-server
      spotifyPlayer
      herdrPackage
    ];
  };

  programs.home-manager.enable = true;

  nix.gc = {
    automatic = true;
    dates = "weekly";
  };

  xdg = {
    enable = true;
    configFile."nix/nix.conf".text = ''
      experimental-features = nix-command flakes
    '';
  };
}
