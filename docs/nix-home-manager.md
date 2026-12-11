# Nix / Home Manager 運用ガイド

> **履歴:** Nixストアは撤去済みです。この文書は旧構成の記録であり、
> 掲載されたNixコマンドやHome Manager世代をそのまま実行・復元できません。
> Zsh・Gitは直接リンクへ切り替え済みで、CLIはHomebrew版です。
> 現状と残作業は [移行計画](nix-exit-plan.md) を参照してください。

このリポジトリでは、CLIツールとNeovimをNixとHome Managerで管理しています。
その他のアプリケーション設定は、引き続き`setup.sh`が作成する直接
シンボリックリンクで管理します。

## 現在の管理構成

| 対象 | 管理方法 |
| --- | --- |
| Git、gh、ghq、fzf、Herdr、jq、lazygit、marp-terminal、Neovim、spotify-player、Starship、Zoxide、Zsh、Oh My Zsh、delta、dotfiles CLI | Home Manager |
| Neovim設定 | `setup.sh`によるリンクとlazy.nvim |
| WezTerm、Karabiner、Starship、Herdr、lazygitの設定 | `setup.sh`によるシンボリックリンク |
| GUIアプリ、Homebrew cask | Homebrew |
| Flutter、Node.js、Pythonなどの言語環境 | 既存のバージョン管理ツール |

Home Manager本体と基本モジュールは26.05系に固定し、CLIパッケージだけ
lock済みのNixpkgs unstableから取得しています。これにより、構成の安定性を
保ちながらCLIのバージョンがHomebrew版より古くなることを避けています。

## ファイルの役割

```text
flake.nix   NixpkgsとHome Managerの入力、apple用構成の入口
flake.lock  取得する依存リビジョンの固定
home.nix    Home Managerで導入するCLIとユーザー設定
nvim/       lazy.nvimによるNeovim設定
nixvim/     旧Nixvim設定と並行検証用package
shell.nix   Zsh、Oh My Zsh、Starship、Zoxide、fzfの設定
setup.sh    ~/.config以下の設定リンクを作成・解除
```

`flake.lock`は手動で編集しません。`nix flake update`などのコマンドで更新し、
設定ファイルと一緒にGitへコミットします。

## 日常の操作

設定を変更したら、リポジトリルートで統合チェックを実行します。

```sh
dotfiles check
```

`dotfiles check`は`nix flake check`、Gitのwhitespace検査、設定リンクのdry-runを
実行します。flake checkにはHome Manager activationとNixvim packageのbuildも
含まれます。問題がなければ新しいgenerationを有効化します。

```sh
home-manager switch --flake .#apple
```

実環境で参照されているコマンド、generation、設定リンク、アプリの設定読込先を
まとめて調べる場合はdoctorを使用します。

```sh
dotfiles doctor
```

現在のgenerationは次で確認できます。

```sh
home-manager generations
```

管理中のCLIがNix版を参照しているか確認するには、ターミナルを開き直してから
次を実行します。

```sh
command -v dotfiles git gh ghq fzf herdr jq lazygit nvim spotify_player starship zoxide delta home-manager
```

各パスが基本的に`/Users/apple/.nix-profile/bin/`から始まれば正常です。
ログインシェルではHomebrewとpyenvの初期化後にNix profileをPATHの先頭へ戻すため、
すでにHome Managerの環境変数を継承しているタブやシェルでもNix版を優先します。

## Zsh設定

共通のZsh設定はHome Managerが生成します。`~/.zshenv`から
`~/.config/zsh`以下の設定を読み込み、Oh My Zsh、Starship、Zoxide、fzf、
autosuggestion、syntax highlightingの初期化もHome Managerが行います。
履歴は50,000件保存し、複数のZshセッションで共有します。入力途中の上下矢印は、
入力済み文字列に一致する履歴だけを検索します。Starshipの設定本体は従来どおり
`setup.sh`が作成する`~/.config/starship.toml`のリンクを使用します。

Goの`GOPATH/bin`をPATHへ追加する際は、`GOTOOLCHAIN=local go env GOPATH`で
インストール済みのGoから取得します。シェル起動やペイン分割でプロジェクト指定の
Go toolchainをダウンロードしないためです。この指定はPATH取得時だけに適用し、
通常の`go build`や`go test`ではプロジェクトのtoolchain選択を維持します。

端末や仕事環境に固有のパス、エイリアスは次のファイルへ置きます。

```text
~/.config/zsh/local.zsh
```

このファイルは存在する場合だけ`.zshrc`の最後に読み込まれます。認証情報や
仕事固有の値をリポジトリへ追加せず、ファイルの権限は`0600`にしてください。
`local.zsh`でPATHを変更した場合は、その明示的な設定が共通設定より後に適用されます。

Zsh設定を変更した後は構成を評価、ビルドしてから反映します。

```sh
nix flake check
nix build --no-link .#homeConfigurations.apple.activationPackage
home-manager switch --flake .#apple
```

反映後は新しいログインシェルを開き、設定場所と主要な連携を確認します。

```sh
echo "$ZDOTDIR"
command -v zsh starship zoxide fzf
bindkey '^R'
```

ghq管理リポジトリをfzfで選んで現在のシェルから移動する場合は`cproj`を使います。
検索語を引数で渡すこともできます。

```sh
cproj
cproj dotfiles
```

選択したリポジトリをHerdr workspaceで開く場合は`wproj`を使います。すでに同じ
リポジトリ内のPaneがあればそのWorkspaceへ移動し、なければ新しく作成します。

```sh
wproj
wproj dotfiles
```

以前の手動設定へ戻す場合は、Home Managerのgenerationを戻してから、移行時に
`~/.local/state/dotfiles/zsh-backup`へ退避した`.zshrc`、`.zprofile`、
`.zshenv`を復元します。

## CLIを追加・削除する

CLI一覧は`home.nix`の`home.packages`で管理します。

### Marpのスライドをターミナルで見る

Home Managerの反映後、WezTermで次のコマンドを実行します。

```sh
marp-terminal slides.md
```

Marp CLIで全ページを高解像度の一時PNGへ変換し、`timg`で縦横比を保ちながら
ターミナルの表示領域に収まる大きさへ拡大して1枚ずつ表示します。
右矢印またはEnterで次へ、左矢印で前へ移動し、Escまたはo24入力の`q`で終了します。
画像の生成にはChrome、
Edge、Firefoxのいずれかが必要です。ローカル画像を表示できるようMarpの
`--allow-local-files`を有効にするため、信頼できるスライドだけを開いてください。
Herdrのサイドバーは残るため、画面をより広く使いたい場合や画像が正しく表示
されない場合は、WezTermの通常タブで実行します。

spotify-playerはNixpkgs unstableの0.24.0を使用します。macOSではNixpkgs既定の
全機能を有効にするとDarwin linkerが異常終了するため、`override`で補助機能を
無効化しています。

```nix
spotifyPlayer =
  (pkgsUnstable.spotify-player.override {
    withDaemon = false;
    withFuzzy = false;
    withImage = true;
    withMediaControl = false;
    withNotify = false;
    withSixel = false;
  }).overrideAttrs
    (old: {
      patches =
        (old.patches or [ ])
        ++ [
          ./patches/spotify-player-preserve-web-api-token.patch
          ./patches/spotify-player-force-kitty-in-herdr.patch
        ];
    });
```

この構成でもTUI、OAuth認証、通常の検索・再生操作、Spotify Connect、カバー画像、
CoreAudioストリーミングは利用できます。daemon、fuzzy matching、メディアキー連携、
デスクトップ通知、sixel表示は利用しません。上流またはNixpkgsでリンク問題が解消
したら、overrideを段階的に外して再検証します。

さらに0.24.0は、librespotセッションを作成するたびに有効なWeb APIトークンを
強制更新し、refresh tokenを失うことがあります。
`patches/spotify-player-preserve-web-api-token.patch`でこの重複更新だけを外します。
期限切れ時に行われる通常のOAuth自動更新は変更しません。上流で修正された版へ
更新するときは、パッチが不要になっていることを確認して削除します。

Herdr内では端末機能の自動照会が外側のWezTermまで届かず、カバー画像が文字ブロック
表示へフォールバックします。`patches/spotify-player-force-kitty-in-herdr.patch`は、
`HERDR_ENV=1`かつ`TERM_PROGRAM=WezTerm`の場合だけKitty graphicsを明示的に選択します。
`~/.config/spotify-player/app.toml`の`cover_img_length = 0`は、検出したセル比率から
カバー画像の列数を自動計算します。HerdrのKitty graphicsは実験的機能のため、
正確な縦横比が必要な場合は`Ctrl+t`または`Cmd+t`で素のWezTermタブを開き、
Herdrを介さず`spotify_player`を起動します。

Zsh、fzf、Git、delta、Starship、Zoxideは`shell.nix`の各`programs`モジュールで
管理します。Gitのuser nameとemailは既存の`~/.gitconfig`に残し、このリポジトリ
では管理しません。deltaは`git diff`、`log`、`show`、`blame`とinteractive staging
の表示に使用します。Home Managerが生成する`~/.config/git/config`から既存の
`~/.gitconfig`をincludeし、`GIT_CONFIG_GLOBAL`で生成済み設定を選択するため、
identityとdelta設定の両方が有効になります。

通常のパッケージ名はNixpkgs Searchで確認します。Herdrは公式flakeを
`flake.nix`のinputへ追加し、`herdrPackage`として渡しています。一覧やinputを
変更した後に検証・反映します。

```sh
nix flake check
home-manager switch --flake .#apple
```

Homebrewから移行する場合は、必ず先にNix版の起動と既存設定・認証の引き継ぎを
確認します。問題がなければ、最後に重複するformulaだけを削除します。

```sh
brew uninstall <formula>
```

GUIアプリやcaskは無理にNixへ移さず、Homebrew管理を継続します。

## 依存を更新する

通常は統合CLIを使い、一時リポジトリでbuildとclosure差分を確認してから
`flake.lock`とHome Managerへ反映します。

```sh
dotfiles update
```

CLIパッケージだけを手動更新する場合は次を使います。

```sh
nix flake update nixpkgs-unstable
nix flake check
home-manager switch --flake .#apple
```

Herdrだけ更新する場合は、`flake.nix`のリリースタグを変更してから次を実行します。

```sh
nix flake update herdr
nix flake check
home-manager switch --flake .#apple
```

Home Managerや安定版Nixpkgsを含めてすべて更新する場合は次を使います。

```sh
nix flake update
nix flake check
home-manager switch --flake .#apple
```

すべての入力を安全な更新フローで確認する場合は`all`を指定します。

```sh
dotfiles update all
```

すべての入力を更新するとHome Manager側の変更も取り込むため、通常は
`nixpkgs-unstable`だけを更新します。更新後は`flake.lock`の差分と主要CLIの
バージョンを確認します。

```sh
git diff -- flake.lock
git --version
gh --version
ghq --version
fzf --version
herdr --version
lazygit --version
spotify_player --version
starship --version
zoxide --version
```

## ロールバック

現在と過去のgenerationを確認します。

```sh
home-manager generations
```

戻したい行に表示されたNix storeパスの`activate`を実行します。

```sh
/nix/store/<generation-path>/activate
```

動作を確認した後、必要であればGit側の`flake.lock`や設定変更も元へ戻します。
generationの切り戻しだけでは、リポジトリ内のファイルは変更されません。

## 設定リンク

Nixのactivationは、既存の設定リンクを管理しません。リンクは
`setup.sh`で確認・作成します。

```sh
./setup.sh --dry-run
./setup.sh
```

正常な場合、dry-runでは次の6リンクが`unchanged`と表示されます。

```text
~/.config/wezterm
~/.config/karabiner
~/.config/starship.toml
~/.config/herdr/config.toml
~/.config/lazygit/config.yml
~/Library/Application Support/codex-history/config.toml
```

Neovim設定は`setup.sh`で`~/.config/nvim`へリンクします。既存の別のファイルや
リンクは上書きしません。旧Nixvimの並行検証には`nix run .#nixvim`を使用します。

Herdrは`~/.config/herdr`へログも保存するため、ディレクトリ全体ではなく
`config.toml`だけをリンクします。`./setup.sh --remove`を実行しても、ログが
残る可能性がある`~/.config/herdr`ディレクトリは削除しません。

現在のLazygitは`~/.config/lazygit`を設定ディレクトリとして返します。
設定ファイルの`config.yml`だけをリンクし、端末固有の状態を保存する`state.yml`は
管理しません。以前の`~/Library/Application Support/lazygit/config.yml`がこの
リポジトリを指すリンクの場合は、`setup.sh`が旧リンクを解除します。

## トラブルシューティング

### spotify-playerの読み込みが終わらない

`spotify_player --version`が0.24.0であることを確認し、Web API用と
ストリーミング用の認証を更新します。

```sh
spotify_player --version
spotify_player authenticate
spotify_player
```

0.24.0の`authenticate`は既存キャッシュを使わず認証をやり直します。
ストリーミングを有効にしているため、ブラウザの認証画面が2回開く場合があります。
認証情報は`~/.cache/spotify-player`へ保存され、リポジトリでは管理しません。

画面は表示されても内蔵デバイスで曲を再生できず、ログに`audio key error 0 1`が
出る場合は、librespot側の既知問題です。公式Spotifyアプリを起動してから
`spotify_player`で`D`を押し、Macの公式Spotifyデバイスへ切り替えます。

### 変更が反映されない

新しいターミナルを開き、コマンドの参照先とgenerationを確認します。

```sh
command -v git
home-manager generations
```

古いシェルではPATHが更新前のまま残ることがあります。

### Flakesが無効と表示される

Home Manager適用後は`~/.config/nix/nix.conf`が生成され、`nix-command`と
`flakes`が有効になります。初回セットアップ前だけはREADME記載の
`NIX_CONFIG`付きbootstrapコマンドを使用します。

### `Git tree is dirty`という警告が出る

未コミット変更があることを示す警告です。ローカルファイルを使った評価自体は
可能ですが、再現性を明確にするため、意図した変更は検証後にコミットします。

### Homebrew版が選ばれる

新しいターミナルで参照先を確認します。

```sh
command -v <command>
```

まだ`/opt/homebrew/bin`を指す場合は、同名formulaが残っていないか確認します。

```sh
brew list --formula | grep '^<formula>$'
```

Nix版が正常に動くことを確認してからHomebrew版を削除します。

### Nix版をすぐ試したい

PATHに依存せず、profile内の実体を直接実行できます。

```sh
~/.nix-profile/bin/ghq --version
```

## 運用上の注意

- `home.stateVersion`はHome Managerを更新しても安易に変更しません。
- `flake.lock`は必ずGit管理し、各マシンで同じ依存を利用します。
- 認証情報やアプリケーションの自動バックアップはNix設定へ追加しません。
- Homebrewを完全に排除することは目的にしません。
- Nix Storeのgarbage collectionは、不要なgenerationを確認してから行います。
