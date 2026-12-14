data "aws_caller_identity" "pipeline_account" {}

data "aws_iam_user" "eks_administrator" {
  user_name = "terraform"
}

locals {
  pipeline_access_policies = {
    plan  = "AmazonEKSAdminViewPolicy"
    apply = "AmazonEKSClusterAdminPolicy"
  }
}

resource "aws_eks_access_entry" "pipeline_access_entries" {
  for_each = local.pipeline_access_policies

  cluster_name  = module.eks.cluster_name
  principal_arn = "arn:aws:iam::${data.aws_caller_identity.pipeline_account.account_id}:role/online-boutique-infrastructure-${var.environment}-${each.key}"
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "pipeline_access_associations" {
  for_each = local.pipeline_access_policies

  cluster_name  = module.eks.cluster_name
  principal_arn = aws_eks_access_entry.pipeline_access_entries[each.key].principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/${each.value}"

  access_scope {
    type = "cluster"
  }
}