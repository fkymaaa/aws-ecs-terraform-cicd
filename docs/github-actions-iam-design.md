# GitHub Actions・IAMの設計

[README](../README.md) · [Terraformの管理単位とState](terraform-state-design.md)

## マージとAWSへの反映は別の操作

| 場面 | 動作 |
| --- | --- |
| 自分の作業ブランチからのPR | `plan` でALBが1台増えるなどの変更予定を確認する |
| 外部フォークからのPR | AWS認証を渡さず、`fmt` と `validate` などを行う |
| `main` へのマージ | コードを取り込む。AWSへの反映は起動しない |
| 実機検証を始める | 手動でワークフローを起動し、対象の `main` コミットで取り直した計画を人が確認・承認してから反映する |

PRでの計画はレビュー用。実際の `apply` には、マージ後に起動した実行回で確認・承認した計画を使う。作成と撤去の両方でこの流れを使う。

## ALBを例にロールの役割を考える

| ジョブ | ロールが許可すること |
| --- | --- |
| `plan` | AWSリソースや対象Stateの参照、Stateロックの作成・解除、その実行回の計画ファイルの保存 |
| 承認後の `apply` | 対象リソースの作成・変更・削除、State更新とロック、その実行回の計画ファイルの読み取り |

**ロールを元に戻す処理は必要か。** `plan` ジョブは `plan` 用ロールで計画を作って終了する。承認後に別の `apply` ジョブが自身の一時的な権限を得る。ジョブの間で渡すのは計画ファイル。次回は再び `plan` ジョブから始まる。S3のロックや計画保存への書き込みは、ALBへの変更権限とは切り分ける。

## 人、GitHub Actions、AWSの役割

人が起動・承認し、GitHub ActionsがAWSに作成を依頼し、AWSがどのロールを使わせるか判定する。GitHubが発行する短時間有効なOIDCトークンでジョブの依頼元を確認する。

- **信頼ポリシー**はロールを使える依頼元を決める。`apply` 用は対象リポジトリの反映用Environmentを対象とする。
- **GitHub側の実行条件**として、公開リポジトリの反映用Environmentでデプロイ元を `main` に絞り、ジョブを承認待ちにする。一人で起動と承認を行う学習環境では、計画を確認して操作を進めるための承認になる。
- **権限ポリシー**はロールでできる操作を決める。たとえば都度撤去を行うため、`apply` 用には検証リソースの作成だけでなく削除も必要になる。具体的なアクションとリソース範囲は実装時に確認する。

## 確認した計画を渡す

同じ実行回の `plan` ジョブが保存したファイルを、承認後の `apply` ジョブが読み取る。別の回で上書きされないよう、S3の保存先を実行回ごとに分ける。再実行も区別するキーにし、対象ファイルがない場合や古い計画が適用できない場合は、反映を止めて再計画・再承認する。

- 保存先の例は `plans/run-101/attempt-1/tfplan`。Stateのキーとは分ける。
- 人は表示された計画を確認し、Terraformはその元になった保存済み計画を適用する。
- 保存済み計画には機密値が入り得るため、公開リポジトリや公開ログへ載せず、非公開S3のアクセス範囲と保存期間を絞る。キーの分離とあわせ、実行回へのひも付けと承認後のすり替え防止を実装時に確認する。

[AWS向けGitHub OIDC](https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/oidc-in-aws)・[GitHub Environmentの保護ルール](https://docs.github.com/en/actions/reference/workflows-and-actions/deployments-and-environments#deployment-protection-rules)・[Terraformの計画ファイル](https://developer.hashicorp.com/terraform/cli/commands/plan#out-filename)
