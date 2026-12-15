data "aws_caller_identity" "karpenter_account" {}

locals {
  karpenter_ec2_resources = [
    for resource in [
      "fleet",
      "instance",
      "volume",
      "network-interface",
      "launch-template",
      "spot-instances-request"
    ] : "arn:aws:ec2:us-east-1:*:${resource}/*"
  ]

  karpenter_cluster_arn = "arn:aws:eks:us-east-1:${data.aws_caller_identity.karpenter_account.account_id}:cluster/${var.cluster_name}"

  karpenter_controller_statements = {
    node-lifecycle = [
      {
        Sid    = "AllowInstanceAccess"
        Effect = "Allow"
        Action = ["ec2:RunInstances", "ec2:CreateFleet"]

        Resource = [
          "arn:aws:ec2:us-east-1::image/*",
          "arn:aws:ec2:us-east-1::snapshot/*",
          "arn:aws:ec2:us-east-1:*:security-group/*",
          "arn:aws:ec2:us-east-1:*:subnet/*",
          "arn:aws:ec2:us-east-1:*:capacity-reservation/*",
          "arn:aws:ec2:us-east-1:*:placement-group/*"
        ]
      },
      {
        Sid      = "AllowLaunchTemplateAccess"
        Effect   = "Allow"
        Action   = ["ec2:RunInstances", "ec2:CreateFleet"]
        Resource = "arn:aws:ec2:us-east-1:*:launch-template/*"

        Condition = {
          StringEquals = {
            "aws:ResourceTag/kubernetes.io/cluster/${var.cluster_name}" = "owned"
          }

          StringLike = {
            "aws:ResourceTag/karpenter.sh/nodepool" = "*"
          }
        }
      },
      {
        Sid    = "AllowResourceCreation"
        Effect = "Allow"

        Action = [
          "ec2:RunInstances",
          "ec2:CreateFleet",
          "ec2:CreateLaunchTemplate"
        ]

        Resource = local.karpenter_ec2_resources

        Condition = {
          StringEquals = {
            "aws:RequestTag/kubernetes.io/cluster/${var.cluster_name}" = "owned"
            "aws:RequestTag/eks:eks-cluster-name"                      = var.cluster_name
          }

          StringLike = {
            "aws:RequestTag/karpenter.sh/nodepool" = "*"
          }
        }
      },
      {
        Sid      = "AllowCreationTagging"
        Effect   = "Allow"
        Action   = "ec2:CreateTags"
        Resource = local.karpenter_ec2_resources

        Condition = {
          StringEquals = {
            "aws:RequestTag/kubernetes.io/cluster/${var.cluster_name}" = "owned"
            "aws:RequestTag/eks:eks-cluster-name"                      = var.cluster_name

            "ec2:CreateAction" = [
              "RunInstances",
              "CreateFleet",
              "CreateLaunchTemplate"
            ]
          }

          StringLike = {
            "aws:RequestTag/karpenter.sh/nodepool" = "*"
          }
        }
      },
      {
        Sid      = "AllowInstanceTagging"
        Effect   = "Allow"
        Action   = "ec2:CreateTags"
        Resource = "arn:aws:ec2:us-east-1:*:instance/*"

        Condition = {
          StringEquals = {
            "aws:ResourceTag/kubernetes.io/cluster/${var.cluster_name}" = "owned"
          }

          StringLike = {
            "aws:ResourceTag/karpenter.sh/nodepool" = "*"
          }

          StringEqualsIfExists = {
            "aws:RequestTag/eks:eks-cluster-name" = var.cluster_name
          }

          "ForAllValues:StringEquals" = {
            "aws:TagKeys" = [
              "eks:eks-cluster-name",
              "karpenter.sh/nodeclaim",
              "Name"
            ]
          }
        }
      },
      {
        Sid    = "AllowResourceDeletion"
        Effect = "Allow"

        Action = [
          "ec2:TerminateInstances",
          "ec2:DeleteLaunchTemplate"
        ]

        Resource = [
          "arn:aws:ec2:us-east-1:*:instance/*",
          "arn:aws:ec2:us-east-1:*:launch-template/*"
        ]

        Condition = {
          StringEquals = {
            "aws:ResourceTag/kubernetes.io/cluster/${var.cluster_name}" = "owned"
          }

          StringLike = {
            "aws:ResourceTag/karpenter.sh/nodepool" = "*"
          }
        }
      }
    ]

    resource-discovery = [
      {
        Sid      = "AllowRegionalDiscovery"
        Effect   = "Allow"
        Resource = "*"

        Action = [
          "ec2:DescribeCapacityReservations",
          "ec2:DescribeImages",
          "ec2:DescribeInstances",
          "ec2:DescribeInstanceStatus",
          "ec2:DescribeInstanceTypeOfferings",
          "ec2:DescribeInstanceTypes",
          "ec2:DescribeLaunchTemplates",
          "ec2:DescribePlacementGroups",
          "ec2:DescribeSecurityGroups",
          "ec2:DescribeSpotPriceHistory",
          "ec2:DescribeSubnets"
        ]

        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "us-east-1"
          }
        }
      },
      {
        Sid      = "AllowAMIParameterRead"
        Effect   = "Allow"
        Action   = "ssm:GetParameter"
        Resource = "arn:aws:ssm:us-east-1::parameter/aws/service/*"
      },
      {
        Sid      = "AllowPricingRead"
        Effect   = "Allow"
        Action   = "pricing:GetProducts"
        Resource = "*"
      },
      {
        Sid      = "AllowInstanceProfileList"
        Effect   = "Allow"
        Action   = "iam:ListInstanceProfiles"
        Resource = "*"
      },
      {
        Sid    = "AllowInstanceProfileRead"
        Effect = "Allow"
        Action = "iam:GetInstanceProfile"
        Resource = [
          aws_iam_instance_profile.karpenter_node_profile.arn,
          "arn:aws:iam::${data.aws_caller_identity.karpenter_account.account_id}:instance-profile/${var.cluster_name}_*"
        ]
      }
    ]

    iam-integration = [
      {
        Sid    = "AllowLegacyInstanceProfileCleanup"
        Effect = "Allow"

        Action = [
          "iam:RemoveRoleFromInstanceProfile",
          "iam:DeleteInstanceProfile"
        ]

        Resource = "arn:aws:iam::${data.aws_caller_identity.karpenter_account.account_id}:instance-profile/${var.cluster_name}_*"
      },
      {
        Sid      = "AllowNodeRolePassing"
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = aws_iam_role.karpenter_node_identity.arn

        Condition = {
          StringEquals = {
            "iam:PassedToService" = "ec2.amazonaws.com"
          }
        }
      },
      {
        Sid      = "AllowSpotServiceLinkedRoleCreation"
        Effect   = "Allow"
        Action   = "iam:CreateServiceLinkedRole"
        Resource = "arn:aws:iam::${data.aws_caller_identity.karpenter_account.account_id}:role/aws-service-role/spot.amazonaws.com/AWSServiceRoleForEC2Spot"

        Condition = {
          StringEquals = {
            "iam:AWSServiceName" = "spot.amazonaws.com"
          }
        }
      }
    ]

    eks-integration = [
      {
        Sid      = "AllowClusterDiscovery"
        Effect   = "Allow"
        Action   = "eks:DescribeCluster"
        Resource = local.karpenter_cluster_arn
      }
    ]

    interruption = [
      {
        Sid      = "AllowInterruptionQueueAccess"
        Effect   = "Allow"
        Resource = aws_sqs_queue.karpenter_interruption_queue.arn

        Action = [
          "sqs:DeleteMessage",
          "sqs:GetQueueUrl",
          "sqs:ReceiveMessage"
        ]
      }
    ]

    zonal-shift = [
      {
        Sid      = "AllowZonalShiftRead"
        Effect   = "Allow"
        Action   = "arc-zonal-shift:GetManagedResource"
        Resource = "*"

        Condition = {
          StringEquals = {
            "arc-zonal-shift:ResourceIdentifier" = local.karpenter_cluster_arn
          }
        }
      }
    ]
  }
}

resource "aws_iam_policy" "karpenter_controller_policies" {
  for_each = local.karpenter_controller_statements

  name = "online-boutique-${var.environment}-karpenter-${each.key}"

  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = each.value
  })
}