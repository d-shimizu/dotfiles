# Claude Code を環境（staging / production など）ごとの設定で起動する
#
# プロジェクト固有の情報はこの関数には持たせず、各プロジェクトの git ルート配下に置く:
#   .claude/mcp/<env>.json  → --mcp-config に渡す（その環境でだけ使う MCP サーバー）
#   .claude/aws/<env>.json  → --settings に渡す（AWS_PROFILE など。claude/rules/aws_cli_rules.md 参照）
#
# 使い方:
#   claude-env                  → このプロジェクトで使える環境の一覧を表示（起動しない）
#   claude-env production       → 該当ファイルを付けて起動
#   claude-env staging -c       → 2 つ目以降の引数はそのまま claude に渡す
#
# 素の claude には手を加えない（付け忘れたときに既定の環境、特に本番に黙ってつながらないように）
claude-env() {
  local root
  root=$(git rev-parse --show-toplevel 2>/dev/null) || root=$PWD

  if [[ $# -eq 0 || "$1" == -* ]]; then
    local -a envs
    envs=( "$root"/.claude/{mcp,aws}/*.json(N:t:r) )
    envs=( ${(u)envs} )
    echo "usage: claude-env <env> [claude の引数...]" >&2
    if (( ${#envs} )); then
      echo "使える環境 ($root): ${(j:, :)envs}" >&2
    else
      echo "$root/.claude/{mcp,aws}/ に環境別の設定がありません" >&2
    fi
    return 1
  fi

  local env="$1"
  shift
  local -a opts
  [[ -f "$root/.claude/mcp/$env.json" ]] && opts+=(--mcp-config "$root/.claude/mcp/$env.json")
  [[ -f "$root/.claude/aws/$env.json" ]] && opts+=(--settings "$root/.claude/aws/$env.json")

  if (( ${#opts} == 0 )); then
    echo "claude-env: $root/.claude/{mcp,aws}/$env.json が見つかりません" >&2
    return 1
  fi

  echo "claude-env [$env]: claude ${opts[*]} $*" >&2
  command claude "${opts[@]}" "$@"
}
