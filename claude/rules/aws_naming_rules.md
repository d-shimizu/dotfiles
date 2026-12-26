---
paths:
  - "**/*.tf"
  - "**/*.tfvars"
  - "**/cdk.json"
  - "**/cdk/**"
  - "**/cloudformation/**"
  - "**/*.cfn.yaml"
  - "**/*.cfn.yml"
  - "**/*.template"
---

# AWS リソースの命名規則

[フューチャー AWS インフラリソース命名規約](https://future-architect.github.io/coding-standards/documents/forAWSResource/AWS%E3%82%A4%E3%83%B3%E3%83%95%E3%83%A9%E3%83%AA%E3%82%BD%E3%83%BC%E3%82%B9%E5%91%BD%E5%90%8D%E8%A6%8F%E7%B4%84.html) をベースに、自分の運用に合わせて調整・追記したもの。

## 適用の優先順位

- リポジトリに既存の命名の決まり(既存コードの命名、リポジトリの CLAUDE.md・ドキュメント)がある場合はそちらを優先する。この規則は決まりがない場合の既定とする
- 既存リソースを規則に合わせるためにリネームしない
  - 多くのリソースは名前の変更で destroy/create(置き換え)になるため。リネームが必要な場合はユーザーに確認する

## 共通ルール

- 基本形は `{env}-{product}-{role}-{usage}`
- 使える文字は小文字英数字とハイフン(`[a-z0-9-]`)のみ。先頭は英字、末尾・連続のハイフンは不可
- AWS サービス名(`ec2`、`s3` など)や `aws` は原則として名前に含めない(VPC エンドポイント、セキュリティグループ、IAM ロール・ポリシーは例外)
- プロジェクト名ではなくプロダクト名を使う

| 要素 | 意味 | 例 |
| --- | --- | --- |
| `{env}` | 環境識別子 | 下表 |
| `{product}` | プロダクト名・システム名(マイクロサービス名を含む) | `fuga` |
| `{role}` | 役割。製品名でもよい | `web` `app` `api` `job` `if` `db` `cache` `ci` / `postgres` `jenkins` |
| `{usage}` | 用途・動作 | `usermaster` `fileupload` |
| `{access}` | `public` / `private` | |
| `{az}` | AZ の末尾 1 文字(AZ を意識する場合のみ) | `a` |
| `{region}` | リージョン略称(マルチリージョン構成時のみ) | `an1`(ap-northeast-1) `ue1`(us-east-1) |

| 環境 | `{env}` |
| --- | --- |
| 本番 | `prod`(`dev` / `stg` と見間違えないよう 4 文字) |
| ステージング | `stg` |
| 受け入れテスト | `uat` |
| 性能テスト | `perf` |
| 開発 | `dev` |
| ローカル | `local` |

- 同じ目的の環境が複数ある場合は連番を付ける(`dev1` `dev2`)
- `test` は意味が曖昧なため使わない

## サービス別パターン

| リソース | パターン | 例 |
| --- | --- | --- |
| VPC / IGW / NAT Gateway | `{env}-{product}` | `stg-fuga` |
| サブネット | `{env}-{product}-{access}-{az}` | `stg-fuga-public-a` |
| ルートテーブル | `{env}-{product}-{access}` | `stg-fuga-private` |
| EIP | `{env}-{product}-{usage}` | `stg-fuga-nat` |
| VPC エンドポイント | `{env}-{product}-{aws_service}` | `stg-fuga-s3` |
| セキュリティグループ | `{env}-{product}-{aws_service}-{usage}` | `stg-fuga-ec2-bastion` |
| EC2 | `{env}-{product}-{role}`(AZ は含めない) | `stg-fuga-web` |
| ALB / NLB / ターゲットグループ | `{env}-{product}-{role}-{usage}-{access}`(Blue/Green は末尾に `-blue` / `-green`) | `stg-fuga-web-api-public` |
| API Gateway | `{env}-{product}-{role}-{usage}-{access}`(REST / HTTP の種別は含めない) | `stg-fuga-web-portal-private` |
| ECS クラスター | `{env}-{product}` | `stg-fuga` |
| ECS サービス / タスク定義 | `{env}-{product}-{role}-{usage}` | `stg-fuga-api-auth` |
| Lambda 関数 | `{env}-{product}-{role}-{usage}` | `stg-fuga-job-checkconsistency` |
| Lambda レイヤー | `{env}-{product}-{runtime}-{usage}` | `stg-fuga-python312-auth` |
| RDS / Aurora クラスター・パラメータグループ | `{env}-{product}-{role}` | `stg-fuga-auth` |
| RDS / Aurora インスタンス | `{env}-{product}-{role}-{連番2桁}` | `stg-fuga-auth-01` |
| DynamoDB テーブル | `{env}-{product}-{usage}` | `stg-fuga-user-accesslog` |
| DynamoDB インデックス | `idx-{連番}` | `idx-1` |
| S3 バケット | `{env}-{product}-{usage}-{account_id}` | `stg-fuga-fileupload-123456789012` |
| S3 バケット(ログ用) | `{env}-{product}-{aws_service}-logs-{account_id}` | `stg-fuga-alb-logs-123456789012` |
| SQS | `{env}-{product}-{usage}`(FIFO は末尾に `.fifo`) | `stg-fuga-processresult.fifo` |
| Kinesis Data Streams | `{env}-{product}-{role}-{usage}` | `stg-fuga-import-iotsensor` |
| EventBridge ルール | `{env}-{product}-{usage}-{source}-{target}`(スケジュールは `{source}` を `schedule`) | `stg-fuga-polling-schedule-lambda` |
| IAM ロール | `{env}-{product}-{aws_service}-{usage}` | `stg-fuga-lambda-api` |
| IAM ポリシー | `{env}-{product}-{aws_service}-{usage}`(再利用する細かいポリシーは `{env}-{product}-allow-{aws_service}-{usage}`) | `stg-fuga-allow-ses-send` |
| IAM ユーザー(人) | `{company}_{username}`(環境名は付けない) | `future_taro_mirai` |
| IAM ユーザー(システム) | `{product}_{usage}`(環境名は付けない) | `fuga_api` |

### 補足

- S3 バケット名は全世界で一意なので、末尾にアカウント ID を付ける。Terraform では `data.aws_caller_identity` の `account_id` を使い、ハードコードしない
- IAM ユーザーだけはアンダースコア区切りとする。それ以外の IAM リソースはハイフン区切り
- RDS のパラメータグループはプロダクト間で共有しない

## 文字数などの制約

名前を組み立てたら、以下の制約に収まるか確認する。超える場合は `{usage}` などを短縮する。

| リソース | 制約 |
| --- | --- |
| ALB / NLB / ターゲットグループ | 32 文字以内 |
| S3 バケット | 3〜63 文字。小文字・数字・ハイフン(アンダースコア不可) |
| RDS / Aurora | 63 文字以内。先頭は英字 |
| Lambda 関数・レイヤー | 64 文字以内 |
| EventBridge ルール | 64 文字以内 |
| IAM ロール | 64 文字以内 |
| SQS | 80 文字以内(`.fifo` を含む) |
| Kinesis Data Streams | 128 文字以内 |

## タグ

- リポジトリに既存のタグの決まり(Terraform の `default_tags` など)がある場合はそちらを優先する
- 決まりがない場合は以下を必須タグとする。キーは PascalCase

| キー | 値 |
| --- | --- |
| `Env` | 環境識別子(`prod` など) |
| `System` | プロダクト名 |
| `Name` | リソース名 |
| `Owner` | 管理する部署(費用の負担先) |
| `Project` | 開発担当チーム |

- 個人情報や機密情報をタグに入れない
- Terraform では個別リソースに書かず、provider の `default_tags` でまとめて付ける(`Name` を除く)
