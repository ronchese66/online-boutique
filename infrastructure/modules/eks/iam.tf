locals {
  addon_identities = {
    vpc-cni = {
      service_account = "aws-node"
      policy_arn      = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
    }

    aws-ebs-csi-driver = {
      service_account = "ebs-csi-controller-sa"
      policy_arn      = "arn:aws:iam::aws:policy/AmazonEBSCSIDriverPolicyV2"
    }
  }
}

resource "aws_iam_role" "addon_identity_roles" {
  for_each = local.addon_identities

  name = "online-boutique-${var.environment}-${each.key}"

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
            "aws:RequestTag/eks-cluster-name"            = "online-boutique-${var.environment}"
            "aws:RequestTag/kubernetes-namespace"       = "kube-system"
            "aws:RequestTag/kubernetes-service-account" = each.value.service_account
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "addon_policy_attachments" {
  for_each = local.addon_identities

  role       = aws_iam_role.addon_identity_roles[each.key].name
  policy_arn = each.value.policy_arn
}