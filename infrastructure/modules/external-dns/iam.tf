resource "aws_iam_policy" "external_dns_permissions" {
  name = "online-boutique-${var.environment}-external-dns"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ManageDNSRecords"
        Effect = "Allow"
        Action = "route53:ChangeResourceRecordSets"

        Resource = "arn:aws:route53:::hostedzone/${var.zone_id}"

        Condition = {
          "ForAllValues:StringEquals" = {
            "route53:ChangeResourceRecordSetsNormalizedRecordNames" = [
              var.domain_name,
              "a-external-dns.${var.domain_name}",
              "aaaa-external-dns.${var.domain_name}",
              "cname-external-dns.${var.domain_name}"
            ]

            "route53:ChangeResourceRecordSetsRecordTypes" = [
              "A",
              "AAAA",
              "TXT"
            ]

            "route53:ChangeResourceRecordSetsActions" = [
              "CREATE",
              "UPSERT",
              "DELETE"
            ]
          }
        }
      },
      {
        Sid    = "ReadDNSRecords"
        Effect = "Allow"
        Action = "route53:ListResourceRecordSets"

        Resource = "arn:aws:route53:::hostedzone/${var.zone_id}"
      },
      {
        Sid    = "DiscoverHostedZones"
        Effect = "Allow"

        Action = [
          "route53:ListHostedZones"
        ]

        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role" "external_dns_identity" {
  name = "online-boutique-${var.environment}-external-dns"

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
            "aws:RequestTag/kubernetes-service-account" = "external-dns"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "external_dns_attachment" {
  role       = aws_iam_role.external_dns_identity.name
  policy_arn = aws_iam_policy.external_dns_permissions.arn
}

resource "aws_eks_pod_identity_association" "external_dns_association" {
  cluster_name    = var.cluster_name
  namespace       = "kube-system"
  service_account = "external-dns"
  role_arn        = aws_iam_role.external_dns_identity.arn

  depends_on = [
    aws_iam_role_policy_attachment.external_dns_attachment
  ]
}