locals {
  state_bucket_arn = "arn:aws:s3:::online-boutique-${data.aws_caller_identity.github_account.account_id}-tfstate"

  state_permissions = {
    dev-plan = {
      read  = ["shared", "dev"]
      write = []
      lock  = ["dev"]
    }
    prod-plan = {
      read  = ["shared", "prod"]
      write = []
      lock  = ["prod"]
    }
    dev-apply = {
      read  = ["shared", "dev"]
      write = ["dev"]
      lock  = ["dev"]
    }
    prod-apply = {
      read  = ["shared", "prod"]
      write = ["prod"]
      lock  = ["prod"]
    }
  }
}

resource "aws_iam_role_policy" "infrastructure_state_access" {
  for_each = local.state_permissions

  name = "terraform-state"
  role = aws_iam_role.infrastructure_pipeline_identities[each.key].name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      [
        {
          Effect   = "Allow"
          Action   = "s3:ListBucket"
          Resource = local.state_bucket_arn
          Condition = {
            StringLike = {
              "s3:prefix" = [
                for environment in each.value.read :
                "${environment}/*"
              ]
            }
          }
        },
        {
          Effect = "Allow"
          Action = "s3:GetObject"
          Resource = [
            for environment in each.value.read :
            "${local.state_bucket_arn}/${environment}/*/terraform.tfstate"
          ]
        },
        {
          Effect = "Allow"
          Action = [
            "s3:GetObject",
            "s3:PutObject",
            "s3:DeleteObject"
          ]
          Resource = [
            for environment in each.value.lock :
            "${local.state_bucket_arn}/${environment}/*/terraform.tfstate.tflock"
          ]
        }
      ],
      length(each.value.write) > 0 ? [
        {
          Effect = "Allow"
          Action = "s3:PutObject"
          Resource = [
            for environment in each.value.write :
            "${local.state_bucket_arn}/${environment}/*/terraform.tfstate"
          ]
        }
      ] : []
    )
  })
}

resource "aws_iam_role_policy" "infrastructure_state_isolation" {
  for_each = local.infrastructure_roles

  name = "state-isolation"
  role = aws_iam_role.infrastructure_pipeline_identities[each.key].name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Deny"
        Action   = "s3:*"
        Resource = "${local.state_bucket_arn}/${startswith(each.key, "dev-") ? "prod" : "dev"}/*"
      }
    ]
  })
}