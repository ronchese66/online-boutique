locals {
  github_oidc_subject = "repo:ronchese66@149719053/online-boutique@1493040741"

  infrastructure_roles = {
    dev-plan = ["environment:dev", "environment:dev-plan"]
    prod-plan  = ["environment:prod"]
    dev-apply  = ["environment:dev"]
    prod-apply = ["environment:prod"]
    }
}

resource "aws_iam_role" "infrastructure_pipeline_identities" {
  for_each = local.infrastructure_roles

  name = "online-boutique-infrastructure-${each.key}"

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
            "token.actions.githubusercontent.com:sub" = [
              for subject in each.value :
              "${local.github_oidc_subject}:${subject}"
            ]
          }
        }
      }
    ]
  })
}