# S3バケット名の定義
resource "aws_s3_bucket" "aws-verification-bucket" {
  bucket = "aws-ecs-terraform-cicd-dev-tfstate"

  tags = {
    Name        = "verification"
    Environment = "Dev"
  }
}

# パブリックアクセスブロック設定
resource "aws_s3_bucket_public_access_block" "aws-verification-bucket" {
  bucket = aws_s3_bucket.aws-verification-bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# SSE-S3（S3が管理するキーによる暗号化）の指定
resource "aws_s3_bucket_server_side_encryption_configuration" "aws-verification-bucket-key-configuration" {
  bucket = aws_s3_bucket.aws-verification-bucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# バージョニング有効化
resource "aws_s3_bucket_versioning" "aws-verification-bucket-key-versioning" {
  bucket = aws_s3_bucket.aws-verification-bucket.id
  versioning_configuration {
    status = "Enabled"
  }
}
