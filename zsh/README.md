# Zsh 設定と移行履歴

**Nixストア撤去後は旧Home Managerリンクが無効です。** 以下のrollbackは
旧ストアが残る場合のみ有効で、現在の環境ではそのまま実行できません。

`zshenv`、`zprofile`、`zshrc` は Home Manager から移行した起動設定です。
`local.zsh` と履歴はリポジトリで管理しません。
Homebrew の Zsh プラグインと既存の `~/.oh-my-zsh` を使います。履歴の上下検索は
従来どおり矢印キーです。

移行候補の配置は `~/.zshenv` → `home-zshenv`、`~/.config/zsh/.zshenv` →
`zshenv`、同 `.zprofile` → `zprofile`、同 `.zshrc` → `zshrc`、
`~/.config/git/config` → `../git/config` です。Gitは通常の読み込み順でこの共通設定と
`~/.gitconfig` の個人設定を読み込みます。`GIT_CONFIG_GLOBAL` が外部から指定された
場合はGitの仕様に従い、指定ファイルがこれらに代わって使われます。
`scripts/migrate-shell.py` は
退避・復旧を含む切替ツールです。独立レビューと fixture 検証を行いました。
引数なしでは dry-run のみを行います。実施前には現在のターミナルを復旧用に残し、
新しいシェルや GUI の起動、Home Manager switch、設定同期、作業ツリーの編集を
一時停止します。旧リンクの退避と新リンクの作成の間は対象が一時的に存在せず、
5本全体も原子的ではありません。

```sh
python3 scripts/migrate-shell.py
# 表示された候補 SHA-256 と対象を確認してから実行する
python3 scripts/migrate-shell.py --apply --expected-digest '<表示されたSHA-256>'
# 失敗時または切替後に戻す場合（他の操作を停止してから）
python3 scripts/migrate-shell.py --rollback '<表示されたmanifest.jsonの絶対パス>'
```

ツールは同じ現行 Home Manager generation のリンクだけを対象とし、旧リンクを
各対象の親ディレクトリに保存します。新規リンクや復旧先が既に存在すると上書きせず
停止します。競合や異常終了時は表示された manifest と各対象・退避リンクを確認し、
不明なファイルを削除せずに保全してください。親ディレクトリが移動された直後の
異常終了時は、manifest の各 `parent_device`・`parent_inode` と `backup` の
ファイル名を手掛かりに移動先を探します。自動 rollback は元の場所に無いバックアップを
勝手に探しません。発見した場所と内容を確認し、競合を保全したまま人手で復旧します。
ロックはこのツール同士にしか効かず、
外部プロセスや電源断による全障害を防ぐものではありません。現行 generation の
ストアと、`local.zsh`、履歴、`~/.gitconfig` の別途バックアップを残します。

移行の進捗、検証条件、復旧手順は [`../docs/nix-exit-plan.md`](../docs/nix-exit-plan.md)
を参照してください。実環境への切り替え前に各リンク先を確認し、競合するファイルを
上書きしないでください。
