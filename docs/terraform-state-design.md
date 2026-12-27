# Terraformの管理単位とState

[README](../README.md) · [初期構築・実機検証・撤去](bootstrap-and-operations.md)

## なぜStateを分けるか

費用を抑えるためにALBとFargateは都度撤去し、ネットワークとECRは次回も使う。Terraformのルート構成とStateを、リソースを一緒に作成・変更・削除する単位で分ける。

| 管理単位 | 管理対象 | State |
| --- | --- | --- |
| 初期構築 | State保存用S3、GitHub Actions用OIDC・IAMロール | 手元に保管。バケット作成時点では保存先のS3がないため |
| 土台 | VPC、パブリックサブネット、ルートテーブル、IGW、ECRなど | 非公開S3の `network/terraform.tfstate` を候補とする |
| 実行環境 | ALB、ターゲットグループ、ECSサービス、専用Security Groupなど | 同じバケットの `runtime/terraform.tfstate` を候補とする |

**専用Security Groupも一緒に消す理由。** 保持自体には追加料金がかからない。一方、転送先を `8080` から変更すると、ターゲットグループとSecurity Groupのルールを一緒に直す。ALBやタスク専用のルールを実行環境と同じ管理単位にすると、変更と撤去の対象が一つの計画で分かる。

## 実行環境へVPCとサブネットのIDを渡す

実行環境には、Security Groupやターゲットグループの所属先となるVPC IDと、ALBやタスクの配置先となるサブネットIDが必要。AWS上のリソースをタグで検索して自動取得する案を採用する。ネットワークを作り直してIDが変わっても手入力をやり直す必要がなく、実行環境側のロールに土台のStateを読む権限を追加せずに済む。

- 検証用アカウントと東京リージョンを前提に、プロジェクト・環境のタグでVPCを1つ特定する。
- そのVPC内で、用途を示すタグから異なるAZのパブリックサブネットを2つ特定する。
- 件数やAZが想定と違う場合は計画を止める。タグ名と具体的な検証方法は実装時に決める。

## S3で何を守るか

| 目的 | 設定方針 |
| --- | --- |
| Stateを公開しない | S3 Block Public Accessを有効にし、許可したIAMロールに対象のキーだけを使わせる |
| 保存中のデータを保護する | SSE-S3を使用する |
| 誤削除や上書きに備える | バージョニングを有効にする |
| 管理対象を取り違えない | 土台と実行環境でStateのキーを分ける |
| 同じStateへの操作が重なるのを防ぐ | S3バックエンドの `use_lockfile` を有効にする |

**バージョニングとロックの違い。** 手元の操作とGitHub Actionsの操作が重なったときに使うのがロック。Stateを誤って上書きした後に以前の版を確認できるようにするのがバージョニング。バケットの保護設定は作成直後に確認し、キーの分離とロックは後続のTerraform実行で確認する。

Stateは継続して使う管理記録。承認待ちの計画ファイルは各実行回専用の一時データなので、Stateとは保存先のキー範囲、アクセス権限、保持期間を分ける。初期構築の手元Stateも最終撤去まで安全に保管する。

[TerraformのS3バックエンド](https://developer.hashicorp.com/terraform/language/backend/s3)・[S3 Block Public Access](https://docs.aws.amazon.com/AmazonS3/latest/userguide/access-control-block-public-access.html)・[SSE-S3](https://docs.aws.amazon.com/AmazonS3/latest/userguide/UsingServerSideEncryption.html)
