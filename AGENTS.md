# AGENTS.md

このリポジトリは、macOS向けの個人用dotfilesです。CLIはHomebrew、Zsh・Gitと
アプリ設定は直接リンク、Neovimはlazy.nvimで管理します。NixとHome Managerは
撤去済みで、旧設定は移行履歴として残しています。

## 管理境界

- CLIは`Brewfile`で管理し、撤去するNix固有CLIの代替は必須としない。
- Zshの共通設定は`zsh/`へ置き、端末・仕事固有の設定は
  `~/.config/zsh/local.zsh`へ置く。後者をリポジトリへ追加しない。
- Neovimは`nvim/`のlazy.nvim設定を使う。WezTerm、
  Karabiner、Starship、Herdr、lazygit、codex-historyの設定リンクは`setup.sh`で管理する。
- 旧Home Manager設定は直接リンクと競合するため、移行完了までそのまま`switch`しない。
- `home.stateVersion`は互換性の基準なので、パッケージ更新に合わせて変更しない。
- `flake.lock`を手動編集しない。

## o24キーバインド

- キーバインドを追加、変更、レビューする前に、必ず
  [`docs/o24-keybindings.md`](docs/o24-keybindings.md)を全文読む。
- アプリケーション設定には、QWERTYの物理位置へ逆変換した値ではなく、
  Karabiner変換後にアプリが受け取るo24入力文字を記述する。
- QWERTYの物理位置を基準にしてよいのは、ユーザーが物理位置またはSpaceレイヤーの
  物理キーを明示した場合だけとする。
- 意図が曖昧な場合は、o24入力文字とQWERTY物理位置の具体例を示して確認する。
- OSの一般的な既定値から設定パスを推測せず、対象アプリ自身のコマンドで実際の
  読込先を確認し、`setup.sh`のリンク先と一致させる。
- 設定ファイル、対応するREADME、キー競合の検証を同じ変更で更新する。

## 安全性

- 認証情報、API key、端末固有の状態、仕事固有の絶対パスをコミットしない。
- Karabinerの`automatic_backups`、Neovimログ、`.DS_Store`を追加しない。
- 既存ファイルや別の場所を指すシンボリックリンクを上書きしない。
- キーバインド、設定リンク、日常の操作方法を変更した場合は、対応するREADMEも
  同じ変更で更新する。

## 検証

通常の変更では、非Nixの移行チェックを実行する。

```sh
./scripts/check-brew
```

Raycast extensionを変更した場合は`cd raycast/ghq-herdr && npm test && npm run typecheck`を
実行する。Zsh設定を変更した場合は、新しいログインシェルで`ZDOTDIR`、主要コマンドの
参照先、補完とキーバインドを確認する。
