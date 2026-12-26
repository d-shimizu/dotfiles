#!/bin/sh
# PreToolUse hook: AWS_PROFILE 未設定時に AWS API を実行する AWS MCP ツールをブロックする。
# proxy は --profile 未指定だと既定の認証チェーン(default プロファイル等)で署名するため、
# ルール(aws_cli_rules.md)の「AWS_PROFILE 未設定なら操作しない」をハーネス側で強制する。
cat >/dev/null

if [ -z "${AWS_PROFILE-}" ]; then
  echo "AWS_PROFILE が未設定のため AWS MCP の実行をブロックしました。<project>/.claude/settings.local.json の env.AWS_PROFILE を設定するか、AWS_PROFILE=<profile> claude で再起動するようユーザーに案内してください。" >&2
  exit 2
fi
exit 0
