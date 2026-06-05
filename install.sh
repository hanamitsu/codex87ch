#!/usr/bin/env bash
# codex87ch インストーラー (macOS / Linux)
# 使い方: git clone して ./install.sh を実行
set -eu

BIN_DIR="$HOME/.local/bin"
LITELLM_DIR="$HOME/.config/litellm"
CODEX_DIR="$HOME/.codex"
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"

log() { echo "[install] $*"; }

mkdir -p "$BIN_DIR" "$LITELLM_DIR" "$CODEX_DIR"

# ---------- 1. codex 本体 ----------
if command -v codex >/dev/null 2>&1 || [ -x "$BIN_DIR/codex" ]; then
  log "codex は既にインストール済み"
else
  log "codex CLI をダウンロードしています..."
  case "$(uname -s)-$(uname -m)" in
    Darwin-arm64)  ASSET="codex-aarch64-apple-darwin.tar.gz" ;;
    Darwin-x86_64) ASSET="codex-x86_64-apple-darwin.tar.gz" ;;
    Linux-aarch64) ASSET="codex-aarch64-unknown-linux-musl.tar.gz" ;;
    Linux-x86_64)  ASSET="codex-x86_64-unknown-linux-musl.tar.gz" ;;
    *) echo "未対応の環境です: $(uname -s)-$(uname -m) (Windowsは README 参照)"; exit 1 ;;
  esac
  TMP=$(mktemp -d)
  curl -sL -o "$TMP/codex.tar.gz" "https://github.com/openai/codex/releases/latest/download/$ASSET"
  tar -xzf "$TMP/codex.tar.gz" -C "$TMP"
  mv "$TMP"/codex-* "$BIN_DIR/codex"
  chmod +x "$BIN_DIR/codex"
  rm -rf "$TMP"
  log "codex インストール完了: $("$BIN_DIR/codex" --version)"
fi

# ---------- 2. uv + LiteLLM ----------
if command -v litellm >/dev/null 2>&1 || [ -x "$BIN_DIR/litellm" ]; then
  log "litellm は既にインストール済み"
else
  if ! command -v uv >/dev/null 2>&1 && [ ! -x "$BIN_DIR/uv" ]; then
    log "uv をインストールしています..."
    curl -LsSf https://astral.sh/uv/install.sh | sh
  fi
  log "LiteLLM をインストールしています (数分かかります)..."
  "$BIN_DIR/uv" tool install "litellm[proxy]" --python 3.12 2>/dev/null \
    || uv tool install "litellm[proxy]" --python 3.12
  log "litellm インストール完了"
fi

# ---------- 3. 設定ファイル ----------
log "設定ファイルを配置しています..."
cp "$REPO_DIR/litellm/config.yaml"   "$LITELLM_DIR/config.yaml"
cp "$REPO_DIR/litellm/codex_fix.py"  "$LITELLM_DIR/codex_fix.py"
cp "$REPO_DIR/codex/local87ch.config.toml" "$CODEX_DIR/local87ch.config.toml"

# ~/.codex/config.toml に model_providers.litellm が無ければ追記
if [ -f "$CODEX_DIR/config.toml" ] && grep -q "model_providers.litellm" "$CODEX_DIR/config.toml"; then
  log "~/.codex/config.toml は設定済み"
else
  cat "$REPO_DIR/codex/config.toml.sample" >> "$CODEX_DIR/config.toml"
  log "~/.codex/config.toml に litellm プロバイダを追記"
fi

# ---------- 4. ラッパー ----------
cp "$REPO_DIR/bin/codex87ch" "$BIN_DIR/codex87ch"
chmod +x "$BIN_DIR/codex87ch"

echo ""
log "インストール完了!"
case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *) echo "  注意: PATH に $BIN_DIR がありません。以下を ~/.zshrc や ~/.bashrc に追加してください:"
     echo "    export PATH=\"\$HOME/.local/bin:\$PATH\"" ;;
esac
echo "  使い方: codex87ch  (同一ネットワーク上のLLMサーバーを自動探索して起動します)"
