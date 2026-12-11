data "aws_caller_identity" "secrets_account" {}

resource "aws_iam_policy" "external_secrets_permissions" {
  name = "online-boutique-${var.environment}-external-secrets"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"

        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret",
          "secretsmanager:GetResourcePolicy",
          "secretsmanager:ListSecretVersionIds"
        ]

        Resource = [
          "arn:aws:secretsmanager:us-east-1:${data.aws_caller_identity.secrets_account.account_id}:secret:online-boutique/${var.environment}/redis-??????",
          "arn:aws:secretsmanager:us-east-1:${data.aws_caller_identity.secrets_account.account_id}:secret:online-boutique/${var.environment}/argocd-??????"
        ]
      }
    ]
  })
}

resource "aws_iam_role" "external_secrets_identity" {
  name = "online-boutique-${var.environment}-external-secrets"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "pods.eks.amazonaws.com"
        }

        Action = [
          "sts:AssumeRole",
          "sts:TagSession"
        ]

        Condition = {
          StringEquals = {
            "aws:RequestTag/eks-cluster-name"           = var.cluster_name
            "aws:RequestTag/kubernetes-namespace"       = "external-secrets"
            "aws:RequestTag/kubernetes-service-account" = "external-secrets"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "external_secrets_attachment" {
  role       = aws_iam_role.external_secrets_identity.name
  policy_arn = aws_iam_policy.external_secrets_permissions.arn
}

resource "aws_eks_pod_identity_association" "external_secrets_association" {
  cluster_name    = var.cluster_name
  namespace       = "external-secrets"
  service_account = "external-secrets"
  role_arn        = aws_iam_role.external_secrets_identity.arn

  depends_on = [
    aws_iam_role_policy_attachment.external_secrets_attachment
  ]
}