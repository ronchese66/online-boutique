resource "aws_iam_role" "application_pipeline_identity" {
  name = "online-boutique-application-pipeline"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_openid_connect_provider.github_provider.arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
            "token.actions.githubusercontent.com:sub" = "repo:ronchese66@149719053/online-boutique@1493040741:ref:refs/heads/main"
          }
        }
      }
    ]
  })
}

resource "aws_iam_policy" "application_ecr_permissions" {
  name = "online-boutique-application-ecr"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage",
          "ecr:DescribeImages"
        ]
        Resource = [
          for service in var.build_services :
          "arn:aws:ecr:us-east-1:${data.aws_caller_identity.github_account.account_id}:repository/online-boutique/${service}"
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "application_ecr_attachment" {
  role       = aws_iam_role.application_pipeline_identity.name
  policy_arn = aws_iam_policy.application_ecr_permissions.arn
}