# macOS の Nix / Home Manager からの移行計画

## 撤去結果

NixのAPFSストア、daemon、GC、ビルドユーザーとグループ、`/etc/nix`、
システムの起動設定を撤去した。通常のZsh PATHとRaycastのNix参照も外した。
ホーム内の旧Nixプロファイル・設定は`~/.local/state/dotfiles-retired-nix.*`へ
退避しており、旧Home Managerリンクやストアは復元されない。`/nix`の空の
マウントポイントは[公式手順](https://nix.dev/manual/nix/stable/installation/uninstall#macos)
に記載のとおり再起動後に消える。

`./scripts/check-brew`とRaycast extensionのテスト・型検査が通り、ログイン
シェルのGit・Neovim・Herdr・ghqがHomebrew版であることを確認した。Spotify・
Nix版`dotfiles`・`nil`・`impl`は代替なしで撤去した。GUIでの操作確認は残る。

以下は撤去前の調査と移行の履歴であり、現在の状態ではない。

**推奨：CLI を Homebrew、設定をこのリポジトリの直接リンク、Zsh / Git を通常の設定ファイルに移す。Nix は代替環境が通るまで残し、最後に外す。** まず普段使いから Nix を外すのと、`/nix` を撤去するのは別の作業。Spotify の代替が通らなければ、そのパッケージだけ Nix に残すか、機能を諦めるかを選ぶ。移行途中で撤去を急ぐ必要はない。

調査対象は `24aeef9` に作業中の変更を加えた状態。`AGENTS.md` の Nixvim に関する記述よりも、今回の現状は `home.nix`・`setup.sh` と実際のリンクを根拠にした。

## 移行の進捗

- [`Brewfile`](../Brewfile) の CLI と言語ツールを Home Manager と並行導入し、`brew bundle check --file=Brewfile --no-upgrade` が通った。`impl` と `nil` は Brewfile 未収録。Spotify と `dotfiles` はまだ Nix 側。`marp-cli`・`timg` を導入し、[`scripts/marp-terminal`](../scripts/marp-terminal) に代替を準備したが、モック描画を使った PTY 試験 `python3 tests/marp-terminal.py` で正常終了時の端末状態復元を確認し、Chrome を使った一時スライド2ページの PNG 生成にも成功した。WezTerm / Herdr での画像表示・中断時の実機確認と PATH 切り替えは未実施。
- `--no-upgrade` は既存のトップレベル formula の更新を抑えるが、新規 formula の依存関係まで固定しない。導入時に Homebrew の Node と複数のライブラリが更新された。
- Home Manager の世代 27、対象リンク・設定ファイル、Zsh 履歴、Git 管理対象と無視されていない未追跡ファイルの作業ツリーを退避済み。全アプリ状態を含む完全バックアップではない。`zsh/` の起動ファイルと `git/config` へ本番リンクを切り替えた。新しいログインシェルでは Homebrew の Git、Herdr、Neovim などが優先され、Spotify・`dotfiles` などは Nix プロファイルが末尾のフォールバックとなる。`sh tests/brew-shell.sh` と `python3 tests/brew-shell-pty.py` は基本的な隔離起動、Git 設定と矢印キーの割り当てを確認するが、対話操作全般までは検証しない。現行リポジトリで主要 Git 設定値は旧・候補間で一致し、Brew 版 `gh auth status` は成功した。Git の別リポジトリ・実ネットワーク認証は未検証。切替ツールの初版は競合・中断時の安全性不足が判明して撤去し、次版を fixture と独立レビューで検証した。上書き禁止の移動、親ディレクトリ固定、復旧記録、停止・同期失敗の注入を確認済み。本番へ適用し、元リンクと manifest は `~/.local/state/dotfiles-shell-migration.*` に保持した。再切替・復旧時にも新規シェル・GUI 起動や Home Manager 操作の一時停止が必要。
- Homebrew の Neovim 0.11.5 を一時コピーと Nix を含まない PATH で試験中。初回は取得がタイムアウトし、誤って `Lazy sync` を実行したコピーでは固定コミットが更新され blink.cmp v2 が起動エラーになった。元の lockfile は変更していない。一時コピーを固定コミットに復元して初期化と blink のライブラリ取得は確認したが、補完や parser の実動作は未検証。TypeScript の一時プロジェクトで `ts_ls` は有効な TypeScript が見つからず起動に失敗した。Brew の TypeScript 7.0.2 がインストール済みでも解消せず、一時プロジェクトに TypeScript 5.9.3 を導入した場合は `ts_ls` の attach を確認した。Vue 用 TypeScript プラグインを選択中の言語サーバーから探索する設定を反映した。隔離コピーと TypeScript 5.9.3 の一時プロジェクトで Brew / Nix の両方を使い、`.ts` と `.vue` の型診断、LSP リクエストによる補完と定義位置を確認した。隔離環境で23種の parser のロード、Lua・TypeScript・Vue の構文木、blink のバッファ補完 UI、Oil、Telescope 検索、Prettier の保存時整形を確認した。blink の LSP 由来補完、実際のキー操作と実プロジェクトは未検証。実プロジェクトと対話操作での受け入れ確認は継続する。
- 作業ツリーの未追跡ファイルを含む一時コピーで `nix run .#check` が成功した。実ツリーの通常実行は Git flake が未追跡の `pi/setup.sh` を取り込まないため失敗する。`./scripts/check-brew` と実ツリーの `./setup.sh --dry-run` は成功した。
- Homebrew の Herdr クライアントを 0.7.3 から 0.9.5 に更新した。稼働中の 0.9.5 サーバーは停止・更新していない。Brew 版の `herdr status` は endpoint・private protocol 両方が互換と報告し、`workspace list` と API snapshot の読み取りに成功した。新しいログインシェルで Brew 版 Herdr の選択を確認した。`wproj`・Raycast や対話操作は未検証。

## 観測した現状

- Apple Silicon Mac。Homebrew の `nvim` は **0.11.5**、現在 PATH で選ばれる Nix プロファイルの `nvim` は **0.12.4** のストアを指す。`~/.config/nvim` はすでに作業ツリーの `nvim/` への直接リンク。つまり移す対象は設定そのものより **Neovim 本体と外部ツール**。`nix run .#nixvim` と flake の Neovim テストは旧構成用。
- Nix のパスとユーザープロファイルを除いた固定 PATH の棚卸しでは、Homebrew の `nvim`・`herdr`・`rg` と OS の `git`・`jq` は見えたが、`gh`・`ghq`・`fzf`・`lazygit`・`starship`・`zoxide`・多数の LSP は見えなかった。この PATH に限った結果で、各ツールのインストール有無を断定するものではない。
- 調査用シェルでは `nix` が PATH に無かったが、`/nix/var/nix/profiles/default/bin/nix --version` は **2.34.7** を返した。`org.nixos.nix-daemon` と `org.nixos.darwin-store` の plist、`backup-before-nix` のシステム設定があり、`/nix/receipt.json` と `/nix/nix-installer` は通常の存在確認では見つからなかった。**上流のマルチユーザーインストールと整合するが、撤去手順を決めるには導入履歴・稼働中のサービス・ボリュームも照合する。**
- `~/.zshenv`、`~/.config/zsh/` 内の `.zshenv`・`.zprofile`・`.zshrc`、`~/.config/git/config`、`~/.config/nix/nix.conf` は Home Manager のストアへのリンク。Home Manager の GC 用 LaunchAgent も配置済み。`./setup.sh --dry-run` は Neovim などの直接リンク7件すべてを `unchanged` と報告した。両者は別管理。

## 代替手段と残る差分

| 対象 | 代替と合格条件 |
| --- | --- |
| 普段の CLI | `home.nix` と `shell.nix` を基準に、`git`、`git-delta`、`gh`、`ghq`、`jq`、`fzf`、`lazygit`、`starship`、`zoxide`、`fd`、`ripgrep` などから小さい `Brewfile` を作る。OS 付属版で十分なものは Brew 側と重複させなくてよい。GUI/cask や既存の言語ランタイムは一緒に移さない。 |
| Neovim / 外部ツール | `neovim` を必要なバージョンで揃え、`nvim/` と `lazy-lock.json` を使う。`home.nix` の全ツールを **実行ファイル名** で照合する（例：`delve` → `dlv`、`gotools` → `goimports` など、`vscode-langservers-extracted` → `vscode-json-language-server`）。Brew に無いものはバージョン付き npm / Go などで補い、配布元と PATH を記録する。Vue は `vue-language-server` の存在だけでは合格にせず、固定した `nvim-lspconfig` が使う設定名と TS 連携を実プロジェクトで確認する。`nil`・`nixfmt` は別の Nix プロジェクトを編集するなら残せる。 |
| Herdr / Raycast | [Homebrew の Herdr formula](https://formulae.brew.sh/formula/herdr) は調査時点で flake と同じ `0.9.5`。既設の Brew 版が同じとは限らない。公式リリースも候補。`wproj`、既存セッション・設定、WezTerm 内の起動を確認。Raycast の既存フォールバックに `~/.nix-profile/bin` があり、シェル資産だけでは Brew のパスを補わない。実際の GUI 起動で使用する `ghq`・`herdr`・`jq`・`gh`・`git`・WezTerm を確認し、Nix への依存とエラー文言を更新する。 |
| `marp-terminal` | [Marp CLI](https://formulae.brew.sh/formula/marp-cli)（または `@marp-team/marp-cli`）、[timg](https://formulae.brew.sh/formula/timg)、[対応ブラウザ](https://github.com/marp-team/marp-cli#readme) を明示し、[`flake.nix`](../flake.nix) のラッパーを独立した Bash スクリプトへ移す。WezTerm 単体と Herdr 内で画像、ページ送り、終了後の TTY 復元を確認。使っていないなら廃止も可。 |
| `spotify_player` | [Homebrew の配布版](https://formulae.brew.sh/formula/spotify_player) は調査時点で `0.25.2`。現行は Darwin で機能を絞った `0.24.0` に、Web API の余計な更新回避、`rspotify` の refresh token 保持、Herdr + WezTerm の Kitty graphics 指定の3パッチを適用している。新しい版での同等性は未確認。認証状態を別にして、複数回のトークン更新、再起動後の検索・再生、Spotify Connect、音声出力、カバー画像を確認する。不可なら Nix の例外として維持、または上流修正版・自前ビルド・別クライアントを選ぶ。 |
| `dotfiles` CLI | [`scripts/dotfiles`](../scripts/dotfiles) は `flake.nix` によるリポジトリ判定、Nix 製のラッパー、プロファイル前提の `doctor`、flake 更新・世代切替の `update` を持つ。Nix なしでも起動する配置に変更し、`check` は静的検査・リンク dry-run・fixture・現行 `nvim/` の smoke test、`doctor` は PATH が**実際に選んだ**コマンドとリンクの診断にする。`update` は Brew / plugin / 固定配布物に分け、不要なら廃止する。flake だけ先に消さない。 |

### 残る Nix 依存の整理結果

| 依存 | 当面の扱い | 完全撤去前の作業 |
| --- | --- | --- |
| `spotify_player` | パッチ済み Nix 版を維持 | 分離した認証環境で Brew 版の再生・更新・画像を検証し、必要なら修正を移植する |
| `marp-terminal` | Nix 版を維持、Brew 版のスクリプトを並行準備 | 実端末で画像と中断時の復元を確認してから PATH を移す |
| `dotfiles` | Nix 版を維持 | 非 Nix の配置・`check`・`doctor`・更新方法と fixture を実装する |
| `nil` / `impl` | Nix 版を維持 | 利用有無と代替配布元・バージョンを決める |
| Zsh / Git / Home Manager | 現行リンクと generation を維持 | 競合・中断に安全な移行と復旧、認証・対話操作を検証する |
| flake / 旧 Nixvim / 他プロジェクト | 維持 | 依存がなくなったことを確認してから各々退役を判断する |

[Brew Bundle の公式説明](https://docs.brew.sh/Brew-Bundle-and-Brewfile)のとおり、`brew bundle check` は導入状況の確認であり、`brew bundle install --no-upgrade` もバージョン固定ではない。`flake.lock` と同等の再現性が必要な例外は、配布元・バージョン・検証方法を別途記録する。`lazy-lock.json` はプラグインのコミットを固定するが、Neovim 本体・parser・LSP まで固定するわけではない。

## 移行順序と合格条件

### 1. 戻れる状態を確保する

`home-manager generations` で現役の世代と `activate` の場所を控え、Nix が使える間はその世代を削除しない。`nix` が見つからないときはまずインストール済みバイナリの絶対パスを確認する。`flake.lock` と既知の動作するリポジトリの状態を保存し、未コミットの `nvim/`・`pi/` なども取りこぼさない（Git flake は未追跡ファイルを入力に含めない）。

ユーザーの Zsh 起動ファイル・履歴、`local.zsh`、Git 設定、Neovim の設定リンクと XDG 上の状態、各アプリの状態を退避する。リンクは**リンク先の記録と、必要な実体のコピー**の両方を残す。`/nix/store` へのリンクだけのバックアップは撤去後に使えない。仕事固有の設定・認証状態はリポジトリ外で保管する。復旧用に今のターミナルを開いたままにする。

### 2. Nix 抜きで予行演習する

Home Manager の PATH や生成設定はまだ変えず、Brew 版を別の環境で試す。単に `/opt/homebrew/bin/nvim` を直接起動しても、継承した PATH から Nix 版 LSP を拾う。以下は、リポジトリルートから実行する **任意の予行演習**。初回はプラグインや parser 取得にネットワークを使う。設定をコピーするため、Lazy が作業ツリーの lockfile を書き換えない。

```sh
preview_dir=$(mktemp -d)
(
  set -eu
  mkdir -p "$preview_dir/config" "$preview_dir/data" \
    "$preview_dir/state" "$preview_dir/cache"
  cp -R "$PWD/nvim" "$preview_dir/config/nvim"
  env -i HOME="$HOME" TERM="${TERM:-xterm-256color}" \
    PATH=/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin \
    XDG_CONFIG_HOME="$preview_dir/config" XDG_DATA_HOME="$preview_dir/data" \
    XDG_STATE_HOME="$preview_dir/state" XDG_CACHE_HOME="$preview_dir/cache" \
    /opt/homebrew/bin/nvim
)
```

`HOME` は維持するため認証やユーザーディレクトリを完全に隔離するものではない。テストにはコピーしたサンプルプロジェクトを使い、必要な npm / Go 等の bin は非 Nix の場所だけ明示的に PATH へ足す。Brew 版 `0.11.5` は現行 `0.12.4` と別バージョンなので、起動だけを合格にしない。`:checkhealth`・`:LspInfo`・`:ConformInfo` に加え、実ファイルで parser、LSP の attach（特に Vue / TS）、formatter・linter、検索、Oil、o24 キーマップを確認する。試験後の一時ディレクトリは内容を確認してから片付ける。

### 3. Zsh / Git の所有を移し、普段の操作で検証する

[`shell.nix`](../shell.nix) を移植元に、macOS の `/bin/zsh -l` で動く起動設定を先に用意する。Homebrew の `shellenv`、補完、履歴と履歴検索、Oh My Zsh、fzf、Starship、`zoxide --cmd cd`、言語ランタイム初期化、`zsh/project-functions.zsh`、最後の `local.zsh` 読み込みを引き継ぐ。`GIT_CONFIG_GLOBAL` の Home Manager 依存を解消し、`~/.gitconfig` の identity と delta の両方を維持する。`git config --show-origin --list` はローカルで確認し、出力をそのまま共有しない。

Home Manager が所有していると確認したリンクだけを、退避後に置き換える。`setup.sh --remove` はこれらの解除には使わない。逆に `setup.sh` 管理のアプリ設定はそのまま残す。切り替え後の `home-manager switch` は旧リンクを再配置したり新しい設定と衝突したりし得るため、試験中の自動・手動更新は止める。

新しいログインシェル、WezTerm / Herdr の新規ペイン、起動し直した Raycast で検証する。ターミナルでは `type -a` や `command -v` で優先順位とリンク先を確認し、通常利用するコマンドが `/nix` や Nix プロファイルへ解決されないことを確かめる。補完・履歴・Git/delta・`cproj`・`wproj`・Raycast のリポジトリ作成/起動に加え、上表の機能を普段の作業で一巡させる。他のリポジトリの `nix develop`、direnv、Pi の起動スクリプト、ユーザーの LaunchAgent なども対象とし、残す例外は明文化する。

### 4. 全部通ってから Nix を撤去する

撤去は別作業として実施する。Home Manager の所有リンク・プロファイル・GC LaunchAgent を棚卸しし、使わなくなったものだけを **Nix が残っている間に**整理する。利用する他ユーザー／プロジェクトがあれば先に調整する。導入元が特定できない場合はこの段階で止める。

- **上流 Nix の macOS マルチユーザー版**と確認できた場合は、[公式アンインストール手順の macOS 節](https://nix.dev/manual/nix/stable/installation/uninstall#macos)に従う。システムのシェル設定はバックアップとの差分を確認し、無関係な変更を巻き戻さない。暗号化ボリュームを含むストア、起動ジョブ、マウント設定を確認する。
- **Determinate Installer 由来**と確認でき、対応するバイナリ・receipt がある場合は、[そのインストーラの手順](https://github.com/DeterminateSystems/nix-installer#uninstalling)を使う。上流手順と混ぜない。

`/nix` を一括削除して済ませない。新規ログイン・再起動後に Nix のジョブ、PATH/シェル初期化、ボリュームのマウント、ぶら下がったリンクを点検し、主要操作を再確認する。移行完了後に README と `AGENTS.md` の管理境界を更新し、退役させる flake / 旧 Nixvim / パッチは別差分で片付ける。

## 戻し方

- **Nix 撤去前**：新設定を退避し、既知の Home Manager 世代の `activate` を使う。直接リンク、Zsh/Git の元ファイル、Neovim やアプリの状態は世代の外なので、別に用意した退避から戻す。新しいログインシェルと GUI で確認する。
- **Nix 撤去後**：旧世代の `activate` はストアに残っていない。必要なら Nix を再導入し、保存したリポジトリと lock から Home Manager を再構築して、退避したユーザー設定を復元する。撤去前と同じ即時ロールバックではない。

**次に実施する一手：** `Brewfile` に最小 CLI を列挙し、Neovim の隔離テストを通す。その後に Zsh/Git を移す。Spotify を残すかどうか、Nix 本体を消せるかどうかは、この順序なら日常環境を壊さずに判断できる。
