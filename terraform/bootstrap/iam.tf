# plan用ロールの信頼ポリシー
resource "aws_iam_role" "aws-ecs-terraform-cicd-dev-plan" {
  name = "aws-ecs-terraform-cicd-dev-plan"

  # Terraform's "jsonencode" function converts a
  # Terraform expression result to valid JSON syntax.
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = "sts:AssumeRoleWithWebIdentity"
        Principal = {
          Federated = data.aws_iam_openid_connect_provider.github.arn
        }
        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
            "token.actions.githubusercontent.com:sub" = "repo:fkymaaa@79068610/aws-ecs-terraform-cicd@1513429851:pull_request"
          }
        }
      }
    ]
  })
}

# plan用ロールのS3権限
resource "aws_iam_role_policy" "plan_state" {
  name = "terraform-plan-state"
  role = aws_iam_role.aws-ecs-terraform-cicd-dev-plan.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "s3:ListBucket"
        Resource = aws_s3_bucket.aws-verification-bucket.arn
      },
      {
        Effect   = "Allow"
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.aws-verification-bucket.arn}/runtime/terraform.tfstate"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
        Resource = "${aws_s3_bucket.aws-verification-bucket.arn}/runtime/terraform.tfstate.tflock"
      }
    ]
  })
}
