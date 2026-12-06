resource "aws_iam_policy" "alb_controller_permissions" {
  name   = "online-boutique-${var.environment}-alb-controller"
  policy = file("${path.module}/iam-policy.json")
}

resource "aws_iam_role" "alb_controller_identity" {
  name = "online-boutique-${var.environment}-alb-controller"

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
            "aws:RequestTag/kubernetes-service-account" = "aws-load-balancer-controller"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "alb_controller_attachment" {
  role       = aws_iam_role.alb_controller_identity.name
  policy_arn = aws_iam_policy.alb_controller_permissions.arn
}

resource "aws_eks_pod_identity_association" "alb_controller_association" {
  cluster_name    = var.cluster_name
  namespace       = "kube-system"
  service_account = "aws-load-balancer-controller"
  role_arn        = aws_iam_role.alb_controller_identity.arn

  depends_on = [
    aws_iam_role_policy_attachment.alb_controller_attachment
  ]
}