# Neovim設定

Nixvim設定をもとに移植した、lazy.nvimによるNeovim設定です。設定は`init.lua`、
`lua/plugins/`と`lua/config/`にあります。`lua/config/migrated.lua`はNixvimが生成した
Luaを移植したもので、既存のキーマップ・見た目・LSP設定を保つための出発点です。
プラグインの取得リビジョンは`lazy-lock.json`で固定します。
プラグインはNeovimのdataディレクトリ内の`dotfiles-lazy`に置き、以前の
LazyVimなどが使っていた`lazy`ディレクトリとは分けます。

## 隔離確認

実際の設定を変更せずに確認できます。次の例はHomebrew版Neovimが
`/opt/homebrew/bin/nvim`にある場合です。初回起動時はプラグインとTreesitter parserの
取得にネットワークが必要です。

```sh
preview_dir=$(mktemp -d)
mkdir -p "$preview_dir/config" "$preview_dir/data" "$preview_dir/state" "$preview_dir/cache"
cp -R "$PWD/nvim" "$preview_dir/config/nvim"
XDG_CONFIG_HOME="$preview_dir/config" XDG_DATA_HOME="$preview_dir/data" \
  XDG_STATE_HOME="$preview_dir/state" XDG_CACHE_HOME="$preview_dir/cache" \
  /opt/homebrew/bin/nvim
```

リポジトリのルートから実行してください。終了後、作成した一時ディレクトリは不要なら
削除できます。設定をコピーするため、プラグイン操作で元のlockfileを書き換えません。

## 切り替え

`./setup.sh --dry-run`で既存設定との競合を確認し、`./setup.sh`で
`~/.config/nvim`へリンクします。既存ファイルや別のリンクは上書きしません。
Neovim本体、言語サーバー、formatterは`Brewfile`で導入します。

主要なo24入力は`k/t/n/s`で左/下/上/右、`<leader>e`でOilサイドバー、
`<leader>ff`でファイル検索です。その他のキーマップは旧設定の
[`../nixvim/README.md`](../nixvim/README.md)を参照してください。
Neovimでは`:Lazy`、`:checkhealth`、`:LspInfo`、`:ConformInfo`を確認できます。

Vueでは、PATHで選ばれた`vue-language-server`の配布物からTypeScriptプラグインを
探索し、見つかった場合に`vue_ls`と`ts_ls`を連携させます。見つからなければ警告し、
Vue連携は無効にします。TypeScriptプロジェクトには対応する`typescript`を導入して
ください。現時点の隔離試験ではTypeScript 5.9.3を使用し、HomebrewのTypeScript 7
だけでは`ts_ls`が起動しませんでした。

隔離環境でプラグインとparserを準備した後、現在の設定を読み込んだNeovimで
`nvim/tests/brew-smoke.lua`を実行すると、主要マップ、parser、外部コマンドの
参照先を点検できます。これはLSPの実プロジェクト検証や対話操作の代わりには
なりません。
