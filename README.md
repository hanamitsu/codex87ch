# codex87ch

OpenAI **Codex CLI** を、同一ネットワーク上の **ローカルLLMサーバー** (mlx-lm / OpenAI互換API) で動かすためのラッパーです。OpenAIのクラウドには一切接続しません。

```
codex87ch
  ├─ ① LLMサーバーのIPを自動探索 (キャッシュ → 同一サブネットのポート8080スキャン)
  ├─ ② LiteLLMプロキシ(:4000)を自動起動 (Responses API → Chat Completions 変換)
  └─ ③ codex --profile local87ch を起動
```

## なぜプロキシが必要?

最新のCodexはOpenAI独自の **Responses API** しか話せません(旧来のChat Completions対応は廃止済み)。ローカルLLMサーバーの多くはChat Completionsのみ対応なので、間に **LiteLLM** を挟んで翻訳します。さらにCodexが送る `developer` ロールをローカルサーバーが受け付けないため、変換フック(`litellm/codex_fix.py`)で吸収しています。

## 必要なもの

- macOS / Linux (WindowsはGit Bashで動作しますが、インストールは手動です)
- `curl`
- 同一ネットワーク上でLLMサーバーが起動していること(下記)

## サーバー側 (LLMを動かすマシン、例: MacBook)

```bash
pip install mlx-lm
mlx_lm.server --model mlx-community/Qwen3.6-35B-A3B-4bit --host 0.0.0.0 --port 8080
```

- `--host 0.0.0.0` が無いと外部から接続できません
- macOSのファイアウォールで着信を許可してください

## クライアント側のセットアップ

```bash
git clone https://github.com/hanamitsu/codex87ch.git
cd codex87ch
./install.sh
```

インストーラーは以下を行います(全てユーザー領域、sudo不要):

1. `codex` CLI バイナリを `~/.local/bin` へ(未インストール時のみ)
2. `uv` + `litellm[proxy]` のインストール(未インストール時のみ)
3. 設定ファイルを `~/.config/litellm/` と `~/.codex/` へ配置
4. `codex87ch` コマンドを `~/.local/bin` へ

## 使い方

```bash
codex87ch
```

これだけです。初回はサーバー探索に10〜30秒かかります(2回目以降はキャッシュで数秒)。

### IPを手動指定したい場合

```bash
echo "192.168.1.30" > ~/.config/litellm/llm_host
```

キャッシュファイルが最優先で使われます。

### 別のモデルを使いたい場合

`~/.codex/local87ch.config.toml` の `model` と `~/.config/litellm/config.yaml` の `model` / `model_name` を合わせて変更してください。

## トラブルシューティング

| 症状 | 対処 |
|---|---|
| `LLMサーバーが見つかりません` | サーバーが `--host 0.0.0.0` で起動しているか、ファイアウォール、同一ネットワークかを確認 |
| 応答が遅い | ローカルLLM(特にreasoningモデル)の仕様です。`~/.config/litellm/proxy.log` に `200 OK` が並んでいれば正常 |
| プロキシ関連のエラー | `pkill -f litellm` で止めてから `codex87ch` を再実行 |
| Windows | Git Bashで `bin/codex87ch` は動きますが、codex本体・litellmは手動インストールが必要です |

## 構成ファイル

| ファイル | 配置先 | 役割 |
|---|---|---|
| `bin/codex87ch` | `~/.local/bin/` | ラッパー本体(探索+プロキシ管理+起動) |
| `litellm/config.yaml` | `~/.config/litellm/` | プロキシ設定(変換ブリッジ有効化) |
| `litellm/codex_fix.py` | `~/.config/litellm/` | developerロール→先頭system統合フック |
| `codex/local87ch.config.toml` | `~/.codex/` | Codexプロファイル(モデル指定) |
| `codex/config.toml.sample` | `~/.codex/config.toml` に追記 | LiteLLMプロバイダ定義 |
