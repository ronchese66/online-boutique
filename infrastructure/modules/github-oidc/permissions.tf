locals {
  infrastructure_apply_environments = toset(["dev", "prod"])
  infrastructure_account_id         = data.aws_caller_identity.github_account.account_id
}

resource "aws_iam_role_policy_attachment" "infrastructure_read_access" {
  for_each = local.infrastructure_roles

  role       = aws_iam_role.infrastructure_pipeline_identities[each.key].name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

resource "aws_iam_role_policy" "infrastructure_apply_permissions" {
  for_each = local.infrastructure_apply_environments

  name = "infrastructure-management"
  role = aws_iam_role.infrastructure_pipeline_identities["${each.key}-apply"].name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "eks:*",
          "elasticache:*",
          "sqs:*",
          "events:*",
          "logs:*",
          "secretsmanager:*"
        ]
        Resource = [
          "arn:aws:eks:us-east-1:${local.infrastructure_account_id}:*/online-boutique-${each.key}",
          "arn:aws:eks:us-east-1:${local.infrastructure_account_id}:*/online-boutique-${each.key}/*",
          "arn:aws:elasticache:us-east-1:${local.infrastructure_account_id}:*:online-boutique-${each.key}*",
          "arn:aws:sqs:us-east-1:${local.infrastructure_account_id}:online-boutique-${each.key}-*",
          "arn:aws:events:us-east-1:${local.infrastructure_account_id}:rule/online-boutique-${each.key}-*",
          "arn:aws:logs:us-east-1:${local.infrastructure_account_id}:log-group:/aws/eks/online-boutique-${each.key}/*",
          "arn:aws:logs:us-east-1:${local.infrastructure_account_id}:log-group:/aws/elasticache/online-boutique-${each.key}/*",
          "arn:aws:secretsmanager:us-east-1:${local.infrastructure_account_id}:secret:online-boutique/${each.key}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "ec2:*",
          "kms:CreateKey"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestTag/Project"     = "online-boutique"
            "aws:RequestTag/Environment" = each.key
            "aws:RequestedRegion"        = "us-east-1"
          }
        }
      },
      {
        Effect = "Allow"
        Action = [
          "ec2:*",
          "kms:*"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:ResourceTag/Project"     = "online-boutique"
            "aws:ResourceTag/Environment" = each.key
            "aws:RequestedRegion"         = "us-east-1"
          }
        }
      },
      {
        Effect = "Allow"
        Action = [
          "iam:CreateRole",
          "iam:DeleteRole",
          "iam:UpdateRole",
          "iam:UpdateAssumeRolePolicy",
          "iam:TagRole",
          "iam:UntagRole",
          "iam:AttachRolePolicy",
          "iam:DetachRolePolicy",
          "iam:PutRolePolicy",
          "iam:DeleteRolePolicy",
          "iam:CreatePolicy",
          "iam:DeletePolicy",
          "iam:CreatePolicyVersion",
          "iam:DeletePolicyVersion",
          "iam:SetDefaultPolicyVersion",
          "iam:TagPolicy",
          "iam:UntagPolicy",
          "iam:CreateInstanceProfile",
          "iam:DeleteInstanceProfile",
          "iam:TagInstanceProfile",
          "iam:UntagInstanceProfile",
          "iam:AddRoleToInstanceProfile",
          "iam:RemoveRoleFromInstanceProfile",
          "iam:PassRole"
        ]
        Resource = [
          "arn:aws:iam::${local.infrastructure_account_id}:role/online-boutique-${each.key}-*",
          "arn:aws:iam::${local.infrastructure_account_id}:policy/online-boutique-${each.key}-*",
          "arn:aws:iam::${local.infrastructure_account_id}:instance-profile/online-boutique-${each.key}-*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "kms:CreateAlias",
          "kms:DeleteAlias",
          "kms:UpdateAlias"
        ]

        Resource = [
          "arn:aws:kms:us-east-1:${local.infrastructure_account_id}:alias/eks/online-boutique-${each.key}",
          "arn:aws:kms:us-east-1:${local.infrastructure_account_id}:alias/online-boutique-${each.key}-eks"
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy" "infrastructure_plan_secrets_access" {
  for_each = local.infrastructure_apply_environments

  name = "terraform-secrets-read"
  role = aws_iam_role.infrastructure_pipeline_identities["${each.key}-plan"].name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "secretsmanager:GetSecretValue"
        Resource = "arn:aws:secretsmanager:us-east-1:${local.infrastructure_account_id}:secret:online-boutique/${each.key}/*"
      }
    ]
  })
}

resource "aws_iam_role_policy" "infrastructure_ssm_connectivity" {
  for_each = local.infrastructure_roles

  name = "eks-connectivity"
  role = aws_iam_role.infrastructure_pipeline_identities[each.key].name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "ssm:StartSession"
        Resource = "arn:aws:ec2:us-east-1:${local.infrastructure_account_id}:instance/*"
        Condition = {
          StringEquals = {
            "ssm:resourceTag/eks:cluster-name" = "online-boutique-${split("-", each.key)[0]}"
          }
          StringLike = {
            "ssm:resourceTag/eks:nodegroup-name" = "online-boutique-${split("-", each.key)[0]}-system-*"
          }
        }
      },
      {
        Effect   = "Allow"
        Action   = "ssm:StartSession"
        Resource = "arn:aws:ssm:us-east-1::document/AWS-StartPortForwardingSessionToRemoteHost"
      },
      {
        Effect   = "Allow"
        Action   = "ssm:TerminateSession"
        Resource = "arn:aws:ssm:us-east-1:${local.infrastructure_account_id}:session/*"
        Condition = {
          StringEquals = {
            "ssm:resourceTag/aws:ssmmessages:session-id" = "$${aws:userid}"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "infrastructure_password_generation" {
  for_each = local.infrastructure_roles

  name = "password-generation"
  role = aws_iam_role.infrastructure_pipeline_identities[each.key].name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "secretsmanager:GetRandomPassword"
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "us-east-1"
          }
        }
      }
    ]
  })
}