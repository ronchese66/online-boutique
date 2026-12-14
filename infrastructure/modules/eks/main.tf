module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "21.30.2"

  name               = "online-boutique-${var.environment}"
  kubernetes_version = local.kubernetes_version

  vpc_id     = var.vpc_id
  subnet_ids = var.private_subnet_ids

  endpoint_private_access = true
  endpoint_public_access  = false

  upgrade_policy = {
    support_type = "STANDARD"
  }

  authentication_mode                      = "API"
  enable_cluster_creator_admin_permissions = false

  access_entries = {
    administrator = {
      principal_arn = data.aws_iam_user.eks_administrator.arn

      policy_associations = {
        cluster_admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  }

  enable_irsa = false

  create_kms_key          = true
  enable_kms_key_rotation = true

  encryption_config = {
    resources = ["secrets"]
  }

  kms_key_aliases = [
    "online-boutique-${var.environment}-eks"
  ]

  enabled_log_types = [
    "api",
    "audit",
    "authenticator"
  ]

  cloudwatch_log_group_retention_in_days = var.log_retention_days

  node_security_group_tags = {
    "karpenter.sh/discovery" = "online-boutique-${var.environment}"
  }

  eks_managed_node_groups = {
    system = {
      name           = "online-boutique-${var.environment}-system"
      instance_types = [var.system_instance_type]
      ami_type       = "AL2023_x86_64_STANDARD"
      capacity_type  = "ON_DEMAND"

      min_size     = var.system_node_count
      max_size     = var.system_node_count
      desired_size = var.system_node_count

      labels = {
        workload = "system"
      }

      taints = {
        system = {
          key    = "CriticalAddonsOnly"
          value  = "true"
          effect = "NO_SCHEDULE"
        }
      }

      iam_role_attach_cni_policy = false
      iam_role_use_name_prefix   = false

      iam_role_additional_policies = {
        SSM = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
      }

      metadata_options = {
        http_endpoint               = "enabled"
        http_tokens                 = "required"
        http_put_response_hop_limit = 1
      }

      block_device_mappings = {
        root = {
          device_name = "/dev/xvda"

          ebs = {
            volume_type           = "gp3"
            volume_size           = var.system_volume_size
            encrypted             = true
            delete_on_termination = true
          }
        }
      }
    }
  }

  addons = {
    vpc-cni = {
      addon_version  = local.addon_versions["vpc-cni"]
      before_compute = true

      configuration_values = jsonencode({
        enableNetworkPolicy = "true"
      })

      pod_identity_association = [
        {
          role_arn        = aws_iam_role.addon_identity_roles["vpc-cni"].arn
          service_account = local.addon_identities["vpc-cni"].service_account
        }
      ]
    }

    eks-pod-identity-agent = {
      addon_version  = local.addon_versions["eks-pod-identity-agent"]
      before_compute = true
    }

    coredns = {
      addon_version = local.addon_versions["coredns"]
    }

    kube-proxy = {
      addon_version = local.addon_versions["kube-proxy"]
    }

    aws-ebs-csi-driver = {
      addon_version = local.addon_versions["aws-ebs-csi-driver"]

      pod_identity_association = [
        {
          role_arn        = aws_iam_role.addon_identity_roles["aws-ebs-csi-driver"].arn
          service_account = local.addon_identities["aws-ebs-csi-driver"].service_account
        }
      ]
    }
  }
}