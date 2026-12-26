---
name: aws-setup
description: Claude Code で AWS を操作するための MCP サーバー・フック・前提ツールの導入状況を確認し、足りないものを入れる。「AWS の MCP をセットアップして」「AWS 操作の準備」「aws-mcp が使えない」「CloudWatch MCP が繋がらない」と言われたときに使う。
---

# AWS 操作のセットアップ

AWS を Claude Code から操作するための構成を確認し、足りないものを導入する。
AWS の操作そのもののルールは `~/.claude/rules/aws_cli_rules.md` に従う。

## 構成要素

| 要素 | 提供元 | 役割 |
|---|---|---|
| aws-mcp | `aws-core@claude-plugins-official` プラグイン | AWS API の実行（`run_script`）・ドキュメント検索など |
| cloudwatch MCP | このプラグイン（`aws-setup`）の `.mcp.json` | CloudWatch Logs / Metrics / Alarms の調査 |
| SessionStart フック | このプラグイン（`hooks/aws-session-identity.sh`） | 起動時に `AWS_PROFILE` と `sts get-caller-identity` の結果をコンテキストに入れる |
| PreToolUse フック | このプラグイン（`hooks/aws-mcp-require-profile.sh`） | `AWS_PROFILE` 未設定時に aws-mcp の API 実行と cloudwatch MCP をブロック |
| 前提ツール | Homebrew など | aws CLI v2・uv/uvx・jq・session-manager-plugin |

MCP サーバーはどちらも `AWS_PROFILE` を Claude Code の環境から引き継ぐ。プロファイル名はここに書かない（プロジェクトの settings の `env.AWS_PROFILE` で決める）。

## 手順

### 1. 状態を確認する

```bash
bash "${CLAUDE_PLUGIN_ROOT}/skills/aws-setup/scripts/check.sh"
```

`CLAUDE_PLUGIN_ROOT` が無い場合は `~/.claude/skills/aws-setup/skills/aws-setup/scripts/check.sh`。
結果をユーザーにそのまま示し、NG / WARN の項目だけ次の手順で対応する。

### 2. 足りないものを入れる（NG の項目のみ）

- **前提ツール**: インストールはユーザーに依頼する（`brew install awscli uv jq` / `brew install --cask session-manager-plugin`）。Claude は実行しない
- **aws-core**: ユーザーの了承を得てから `claude plugin install aws-core@claude-plugins-official` を実行する
- **aws-setup プラグインの配置**: dotfiles から symlink する（ユーザーの了承を得てから）
  ```bash
  ln -s ~/workspace/github.com/d-shimizu/dotfiles/claude/plugins/aws-setup ~/.claude/skills/aws-setup
  ```

インストール・配置のあとは Claude Code の再起動が必要。

### 3. 旧設定との重複を片付ける（WARN の項目のみ）

- **settings.json の旧フック登録**: Claude は settings ファイルを書き換えない。`~/.claude/settings.json` の `hooks.SessionStart` / `hooks.PreToolUse` から `~/.claude/hooks/aws-*.sh` を呼ぶエントリを削除するようユーザーに依頼する
- **旧 cloudwatch-mcp-server**: ユーザーの了承を得てから `claude mcp remove cloudwatch-mcp-server -s user`

### 4. 再起動後に確かめる

- `/mcp` で `plugin:aws-core:aws-mcp` と `plugin:aws-setup:cloudwatch` が connected
- 起動時に `AWS_PROFILE=... / Account=... / Arn=...` が表示される（`AWS_PROFILE` 設定時）
- もう一度 check.sh を実行して NG / WARN が無いこと

## トラブルシューティング

- **cloudwatch MCP が failed**: Python 3.10 で入る scipy のバイナリが新しい macOS で読み込めない（`dlopen ... zero-fill section`）。`.mcp.json` で `--python 3.12` を指定しているのはこのため。版を上げるときは `uvx --python 3.12 awslabs.cloudwatch-mcp-server@<版>` で initialize に応答するか確かめてから
- **認証エラー**: 別のプロファイルで再試行しない。ユーザーに `! aws sso login` を依頼する
