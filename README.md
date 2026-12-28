# AWS ECS・Terraform・GitHub Actions 学習プロジェクト

AWSのコンテナ基盤を題材に、要件定義、基本設計、Terraformによる構築、GitHub Actionsによる変更管理を学ぶ個人プロジェクトです。各構成を選んだ理由と、動作や安全性をどう確認するかを記録します。

## 初回の目標

- PRでTerraformの変更予定を確認し、マージ前に差分を説明できる。
- 普段の端末からALB経由でアプリの `/health` にアクセスし、`200 OK` を確認できる。ALB側でもFargateタスクが `healthy` であることを確認する。
- 実機検証の回だけALBとECS/Fargateを稼働させ、終了時に撤去する。ネットワークやECRなどの土台は最終撤去まで再利用する。

## 構成と前提

個人の検証用AWSアカウントと東京リージョン（`ap-northeast-1`）を使用します。リポジトリは公開運用を想定し、認証情報、Terraform State、保存した計画ファイルはGitに登録しません。

アプリへの通信は **構築者の端末 → インターネット向けALB → ECS/Fargate** です。FargateタスクはECRからイメージを取得し、CloudWatch Logsへログを送信します。構築にはTerraformとAWSへの認証環境、初回イメージの準備にはDockerを使う想定です。ツールの採用バージョンは実装時に決めます。

## 現在地と進め方

検証用AWSアカウントの初期設定を行い、作業用IAMユーザー `aws-verification` でCLIにログインできることを確認しました。2026年12月28日にState保存用S3の作成をコンソールで確認しました。公開ブロック・SSE-S3・バージョニングの設定と、一時構成によるS3バックエンドのState保存・ロックも確認済みです。次はPR本文に検証結果を反映します。

1. 検証用AWSアカウントを準備し、S3とGitHub Actionsの認証を初期構築する。
2. ネットワークとECRを準備し、最初のアプリイメージを手元から登録する。
3. PRの `plan` を確認して `main` にマージする。実機検証時はGitHub Actionsを手動起動し、計画を承認してから反映する。
4. 正常性を検証した後、削除計画を承認して実行環境を撤去する。学習完了時は保持していた土台と初期構築分も撤去する。

## ドキュメント

### 日付別の作業記録

- [2026年12月27日 要件定義と基本設計](docs/work-log/2026-12-27.md)
- [2026年12月28日 AWSアカウント準備とState保存用S3の構築](docs/work-log/2026-12-28.md)

### 設計資料

| 資料 | 内容 |
| --- | --- |
| [学習計画](PLAN.md) | 合意した要件、受け入れ条件、進め方 |
| [要件定義・基本設計の復習ノート](docs/design-review-notes.md) | ALBとECSの通信、ネットワーク配置、費用を踏まえた都度撤去の経緯 |
| [Terraformの管理単位とState](docs/terraform-state-design.md) | 土台と実行環境の分離、IDの自動取得、S3とロック |
| [GitHub Actions・IAMの設計](docs/github-actions-iam-design.md) | PR、手動反映、OIDC、承認した計画ファイルの受け渡し |
| [初期構築・実機検証・撤去](docs/bootstrap-and-operations.md) | 作成順序、初回のS3実装、各回の検証と片付け |
