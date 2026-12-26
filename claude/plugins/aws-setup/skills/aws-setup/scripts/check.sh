#!/bin/bash
# AWS 操作用セットアップの状態を確認する（読み取りのみ。何も変更しない）
# 出力: 各項目を OK / NG / WARN で 1 行ずつ
set -uo pipefail

ok()   { printf 'OK   %s\n' "$*"; }
ng()   { printf 'NG   %s\n' "$*"; }
warn() { printf 'WARN %s\n' "$*"; }

echo "== 前提ツール"
for c in aws uv uvx jq session-manager-plugin; do
  if p=$(command -v "$c" 2>/dev/null); then ok "$c ($p)"; else ng "$c が見つかりません"; fi
done
if command -v aws >/dev/null 2>&1; then
  aws --version 2>&1 | grep -q '^aws-cli/2' && ok "AWS CLI v2" || ng "AWS CLI が v2 ではありません: $(aws --version 2>&1)"
fi

echo "== プラグイン"
installed=$(jq -r '.plugins | keys[]' "$HOME/.claude/plugins/installed_plugins.json" 2>/dev/null)
enabled=$(jq -r '.enabledPlugins // {} | to_entries[] | select(.value) | .key' "$HOME/.claude/settings.json" 2>/dev/null)
if grep -qx 'aws-core@claude-plugins-official' <<<"$installed"; then
  grep -qx 'aws-core@claude-plugins-official' <<<"$enabled" && ok "aws-core (aws-mcp) インストール・有効" || warn "aws-core はインストール済みだが有効になっていません"
else
  ng "aws-core が未インストール"
fi
link="$HOME/.claude/skills/aws-setup"
if [[ -f "$link/.claude-plugin/plugin.json" ]]; then
  ok "aws-setup プラグイン配置済み ($link -> $(readlink "$link" 2>/dev/null || echo 実体))"
else
  ng "aws-setup プラグインが $link にありません"
fi

echo "== 旧設定との重複"
dup=$(jq -r '[.hooks // {} | .[]?[]?.hooks[]?.command | select(test("\\.claude/hooks/aws-"))] | .[]' "$HOME/.claude/settings.json" 2>/dev/null)
if [[ -n "$dup" ]]; then
  warn "~/.claude/settings.json に旧 AWS フックの登録が残っています（プラグインと二重に動きます。手で削除してください）:"
  sed 's/^/       /' <<<"$dup"
else
  ok "settings.json に旧 AWS フックの登録なし"
fi
if jq -e '.mcpServers["cloudwatch-mcp-server"]' "$HOME/.claude.json" >/dev/null 2>&1; then
  warn "user スコープに旧 cloudwatch-mcp-server が残っています（claude mcp remove cloudwatch-mcp-server -s user）"
else
  ok "旧 cloudwatch-mcp-server の登録なし"
fi

echo "== AWS 認証（このシェルの環境）"
if [[ -z "${AWS_PROFILE-}" ]]; then
  warn "AWS_PROFILE が未設定（プロジェクトの settings の env.AWS_PROFILE か claude-env で渡す）"
else
  if id=$(aws sts get-caller-identity --output json 2>&1); then
    ok "AWS_PROFILE=$AWS_PROFILE / $(jq -r '.Arn' <<<"$id")"
  else
    ng "AWS_PROFILE=$AWS_PROFILE の認証に失敗: $(tail -n 1 <<<"$id")（! aws sso login）"
  fi
fi
