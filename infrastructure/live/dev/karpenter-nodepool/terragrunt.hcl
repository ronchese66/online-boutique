include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/karpenter-nodepool"
}

generate "kubernetes_provider" {
  path      = "kubernetes_override.tf"
  if_exists = "overwrite_terragrunt"
  contents  = file("${get_parent_terragrunt_dir()}/kubernetes_override.tf")
}

dependency "eks" {
  config_path = "../eks"

  mock_outputs = {
    cluster_name = "online-boutique-dev"
  }

  mock_outputs_allowed_terraform_commands = [
    "plan",
    "validate"
  ]
}

dependency "karpenter" {
  config_path = "../karpenter"

  mock_outputs = {
    instance_profile_name = "online-boutique-dev-karpenter-node"
  }

  mock_outputs_allowed_terraform_commands = [
    "plan",
    "validate"
  ]
}

inputs = {
  cluster_name          = dependency.eks.outputs.cluster_name
  instance_profile_name = dependency.karpenter.outputs.instance_profile_name
  root_volume_size      = 30
  consolidate_after     = "5m"

  nodepools = {
    critical = {
      capacity_types = ["on-demand"]
      cpu_limit      = "6"
      memory_limit   = "24Gi"
    }

    flexible = {
      capacity_types = ["spot", "on-demand"]
      cpu_limit      = "4"
      memory_limit   = "16Gi"
    }
  }
}