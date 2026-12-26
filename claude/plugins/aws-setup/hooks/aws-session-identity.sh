#!/bin/sh
# SessionStart hook: AWS_PROFILE が設定されている場合、プロファイル名と sts get-caller-identity の結果を
# ユーザー表示(systemMessage)と Claude のコンテキスト(additionalContext)に注入する。
# aws_cli_rules.md の「セッションで最初に AWS を操作する前に確認する」手順を自動化するもの。
cat >/dev/null

[ -z "${AWS_PROFILE-}" ] && exit 0

if identity=$(aws sts get-caller-identity --output json 2>&1); then
  account=$(printf '%s' "$identity" | jq -r '.Account')
  arn=$(printf '%s' "$identity" | jq -r '.Arn')
  msg="AWS_PROFILE=${AWS_PROFILE} / Account=${account} / Arn=${arn}"
  ctx="AWS 認証情報の確認結果(SessionStart フックで取得済み): ${msg}。AWS MCP を使う前に、MCP 側の sts GetCallerIdentity がこのアカウント・ロールと一致するか確認すること。"
else
  msg="AWS_PROFILE=${AWS_PROFILE} の認証に失敗しました: $(printf '%s' "$identity" | tail -n 1)"
  ctx="${msg}。AWS を操作せず、ユーザーに ! aws sso login の実行を依頼すること。別のプロファイルで再試行しないこと。"
fi

jq -n --arg msg "$msg" --arg ctx "$ctx" \
  '{systemMessage: $msg, hookSpecificOutput: {hookEventName: "SessionStart", additionalContext: $ctx}}'
exit 0
