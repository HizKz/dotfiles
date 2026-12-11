# dotfiles

HomebrewでCLIを導入し、Zsh・Gitとアプリケーション設定を直接シンボリックリンクで
管理するmacOS向けの個人用dotfilesです。Nix / Home Managerは撤去済みです。

Nix / Home Manager の撤去状況と復旧上の注意は
[`docs/nix-exit-plan.md`](docs/nix-exit-plan.md)を参照してください。
CLIの一覧は[`Brewfile`](Brewfile)で管理します。
`brew bundle install --file=Brewfile --no-upgrade`は既存formulaの更新を抑えますが、
導入に必要な依存formulaは更新される場合があります。
非Nixチェックは`./scripts/check-brew`で実行できます。実端末・GUIでの
確認までは含みません。

## 配置場所

```text
~/ghq/github.com/Hizkz/dotfiles
```

## 初回セットアップ

Homebrewを導入した後、リポジトリを取得し、Brewfileを適用します。

```sh
brew install ghq
ghq get -p Hizkz/dotfiles
cd ~/ghq/github.com/Hizkz/dotfiles
brew bundle install --file=Brewfile --no-upgrade
```

Zsh・Gitの直接リンクは[`zsh/README.md`](zsh/README.md)を参照してください。
`setup.sh`はこれらのリンクを作成しません。クリーンな新規環境向けの
Zsh・Git自動セットアップはまだ用意していません。

## 設定リンク

リンクを作成する前に変更内容を確認します。

```sh
./setup.sh --dry-run
```

リンクを作成します。

```sh
./setup.sh
```

管理しているリンクを解除します。

```sh
./setup.sh --remove
```

## 日常の操作

設定と実環境のリンクを検証します。

```sh
./scripts/check-brew
```

依存の確認と更新は`brew bundle check --file=Brewfile --no-upgrade`および
`brew bundle upgrade --file=Brewfile`を使います。更新は既存のformulaや依存に
影響するため、実行前に対象を確認してください。

## 管理範囲

CLIはHomebrew版を使います。Spotify、Nix版`dotfiles` CLIなどは撤去しました。
Zsh・Gitは直接リンクで管理します。
Neovim設定はlazy.nvimで管理します。GUIアプリ、Homebrew cask、
言語ランタイムは引き続きそれぞれの既存手段で管理します。

Zshの共通設定は[`zsh/`](zsh/README.md)で管理します。`shell.nix`は移行前の
Home Manager設定として残しています。端末や仕事環境に固有の
設定は`~/.config/zsh/local.zsh`へ置きます。このファイルは存在する場合だけ
読み込まれ、Gitでは管理しません。

Zshでは履歴候補と構文ハイライトが有効です。入力途中で上下矢印を押すと、
入力済み文字列に一致する履歴だけを検索します。ghq管理リポジトリへ移動する
`cproj`と、Herdr workspaceで開く`wproj`も利用できます。

## Pi Coding Agent

拡張とサブエージェントの導入は [Pi 開発環境](pi/README.md) を参照してください。

## Codex・Pi の共通指示

会話の設定は [`agent/AGENTS.md`](agent/AGENTS.md) で管理します。Codex と Pi の
グローバル設定へリンクするには、両方を終了してから次を実行します。

```sh
python3 agent/setup.py --dry-run
python3 agent/setup.py
```

既存の Codex の `AGENTS.md` を移行するときは、内容を確認したうえで
`python3 agent/setup.py --dry-run --migrate-codex`、続いて
`python3 agent/setup.py --migrate-codex` を実行します。元のファイルは
Codex ディレクトリ内の `dotfiles-agents-backup.*` に退避します。Pi 側の既存ファイルや
別のリンクは上書きしません。競合した場合は内容を確認して別の場所に移してください。
独自の場所を使う場合は `--codex-dir` と `--agent-dir` を指定できます。既定値は
それぞれ `CODEX_HOME` と `PI_CODING_AGENT_DIR`、未設定なら `~/.codex` と
`~/.pi/agent` です。解除は `python3 agent/setup.py --remove` で行い、退避した
ファイルは自動復元しません。設定は新しいセッションから読み込まれます。

## Raycast

### おすすめの初期設定

Raycastで`Settings`を開き、ログイン時起動を有効にします。SpotlightやRectangleと
併用する場合は、Raycastの起動キーとウィンドウ管理の割り当てはそのままにします。

- **Clipboard History**: `Disabled Applications`にProton Passのデスクトップアプリを
  追加し、`Keep history for`を`1 Week`にします。ブラウザ拡張版からコピーする場合は
  ブラウザ自体を除外するか、機密情報を残したくない場合は履歴を無効にします。
- **Favorites**: `Open Repository in Herdr`、`Clipboard History`、`Search Snippets`を
  検索し、それぞれのアクションパネルで`Add to Favorites`を選びます。

### ローカル拡張とインポート

リポジトリ候補を表示するローカル拡張は、リポジトリのルートから次のコマンドで
Raycastに登録します。

```sh
cd raycast/ghq-herdr
npm ci
npm run dev
```

Raycastで`Open Repository in Herdr`を開き、リポジトリ名や
`Hizkz/dotfiles`のような所属付きの名前でフォルダ候補を絞り込みます。
候補を選んでEnterを押すと、そのリポジトリで作業中のワークスペースに切り替わります。
該当するワークスペースがなければ新しく作成され、成功時にRaycastが閉じます。
WezTermが終了していれば起動してHerdrに接続し、
WezTermが起動中でHerdrサーバーが停止中なら、新しいタブでHerdrを起動します。

Raycastの`Create Repository`では、GitHub CLIで認証中の個人アカウントと
`Private`を確認し、リポジトリ名を入力して作成します。GitHubへの作成に成功すると、
`ghq get`でghqの設定したrootにクローンし、Herdrで開きます。名前に使えるのは
英数字・`.`・`-`・`_`で、1〜100文字です。`.`、`..`、`.git`で終わる名前は
指定できません。同名のGitHubリポジトリや既存のローカル保存先は上書きしません。

事前に`gh auth login --hostname github.com`で認証し、Gitによる非公開リポジトリの
クローンにも認証を設定してください（HTTPSの場合は`gh auth setup-git`）。
`gh`、`ghq`、`git`、`herdr`、`wezterm`、`jq`とWezTermアプリが必要です。
GitHub作成時にエラーになった場合は、通信途中で作成が成功した可能性もあるため、
再試行前にGitHub上の状態を確認します。作成後にクローンが失敗した場合は、表示される
`ghq get`コマンドで復旧できます。既存のローカル保存先がある場合は先に内容を確認して
ください。Herdrの起動だけ失敗した場合は、`Open Repository in Herdr`から開けます。
エラー画面では`Copy Recovery Instructions`で復旧手順をコピーできます。

拡張のfixtureテストはNode.js 24で`cd raycast/ghq-herdr && npm test`、型検査は
`npm run typecheck`、ビルド確認は`npm run build`で実行できます。

Raycastの`Import Quicklinks`と`Import Snippets`で、それぞれ
[`quicklinks.json`](raycast/quicklinks.json)と[`snippets.json`](raycast/snippets.json)を
読み込みます。日付とMarkdownチェックリストは`Search Snippets`から挿入できます。

Clipyから切り替えるときは、RaycastのClipboard Historyでコピーと貼り付けを試し、
Raycastのログイン時起動と履歴の除外アプリを確認します。Clipyのログイン時起動を
オフにして終了し、RaycastのSettings → ShortcutsでClipboard Historyに`⇧⌘V`を
割り当てます。Clipyへ戻す場合はRaycastの割り当てを解除してからClipyを起動し、
Clipyのログイン時起動を再度有効にします。

## 管理対象のリンク

```text
~/.config/nvim          -> <repository>/nvim
~/.config/wezterm       -> <repository>/wezterm
~/.config/karabiner     -> <repository>/karabiner
~/.config/starship.toml -> <repository>/starship/starship.toml
~/.config/herdr/config.toml -> <repository>/herdr/config.toml
~/.config/lazygit/config.yml -> <repository>/lazygit/config.yml
~/Library/Application Support/codex-history/config.toml -> <repository>/codex-history/config.toml
```

Neovimの移行手順と検証方法は[`nvim/README.md`](nvim/README.md)を参照してください。

Karabinerの設定構成、反映確認、トラブルシューティングは
[`karabiner/README.md`](karabiner/README.md) を参照してください。

WezTermはログインzshで起動し、普段のタブ・ペイン操作はWezTermで行います。
セッションを残したい作業では、シェルから`herdr`を実行して接続します。
HerdrとWezTermの役割分担、起動方法、キーバインド、セッション運用は
[`herdr/README.md`](herdr/README.md) を参照してください。

Lazygitのo24向けキーバインドと操作方法は
[`lazygit/README.md`](lazygit/README.md) を参照してください。

o24対応アプリのキーバインドを変更するときの共通ルールは
[`docs/o24-keybindings.md`](docs/o24-keybindings.md)を参照してください。

codex-historyの設定構成、反映方法、検証方法は
[`codex-history/README.md`](codex-history/README.md) を参照してください。

LazygitのmacOS固有の状態は同じディレクトリの`state.yml`に保存されますが、
端末固有のため管理対象には含めません。

Herdrの設定を変更した後、実行中のセッションへ反映するには設定を再読み込みします。

```sh
herdr server reload-config
```

Codexセッションの復元情報もHerdrへ連携する場合は、任意でintegrationを
インストールします。この操作は`~/.codex/hooks.json`、`config.toml`、
`herdr-agent-state.sh`を変更します。

```sh
herdr integration install codex
herdr integration status
```

連携を解除する場合は次を実行します。アンインストールしても
`config.toml`の`features.hooks`設定は残ります。

```sh
herdr integration uninstall codex
```

セットアップスクリプトは何度実行しても同じ結果になります。既存のファイル、
ディレクトリ、別の場所を指すリンク、リンク切れのシンボリックリンクは
上書きしません。変更前にすべての配置先を確認するため、競合が1件でもあれば
処理全体を中止します。`--remove` では、現在のリポジトリを指すリンクだけを
解除します。

リポジトリを移動する場合は、移動前に `./setup.sh --remove` を実行し、
移動後の場所で `./setup.sh` を再実行してください。

このリポジトリには、明示的に管理する設定だけを追加します。
`gh/hosts.yml` や `neonctl/credentials.json` など、アプリケーションの
認証情報は追加しないでください。
