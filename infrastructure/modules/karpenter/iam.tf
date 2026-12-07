resource "aws_iam_role" "karpenter_node_identity" {
  name = "online-boutique-${var.environment}-karpenter-node"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "ec2.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "karpenter_node_permissions" {
  for_each = toset([
    "AmazonEKSWorkerNodePolicy",
    "AmazonEC2ContainerRegistryPullOnly"
  ])

  role       = aws_iam_role.karpenter_node_identity.name
  policy_arn = "arn:aws:iam::aws:policy/${each.value}"
}

resource "aws_iam_instance_profile" "karpenter_node_profile" {
  name = "online-boutique-${var.environment}-karpenter-node"
  role = aws_iam_role.karpenter_node_identity.name
}

resource "aws_eks_access_entry" "karpenter_node_access" {
  cluster_name  = var.cluster_name
  principal_arn = aws_iam_role.karpenter_node_identity.arn
  type          = "EC2_LINUX"
}

resource "aws_iam_role" "karpenter_controller_identity" {
  name = "online-boutique-${var.environment}-karpenter-controller"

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
            "aws:RequestTag/kubernetes-namespace"       = "kube-system"
            "aws:RequestTag/kubernetes-service-account" = "karpenter"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "karpenter_controller_attachments" {
  for_each = aws_iam_policy.karpenter_controller_policies

  role       = aws_iam_role.karpenter_controller_identity.name
  policy_arn = each.value.arn
}

resource "aws_eks_pod_identity_association" "karpenter_controller_association" {
  cluster_name    = var.cluster_name
  namespace       = "kube-system"
  service_account = "karpenter"
  role_arn        = aws_iam_role.karpenter_controller_identity.arn
}