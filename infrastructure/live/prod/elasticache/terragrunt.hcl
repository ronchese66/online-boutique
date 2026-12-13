include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/elasticache"
}

dependency "vpc" {
  config_path = "../vpc"

  mock_outputs = {
    vpc_id = "vpc-00000000000000000"

    private_subnet_ids = [
      "subnet-00000000000000001",
      "subnet-00000000000000002"
    ]
  }

  mock_outputs_allowed_terraform_commands = [
    "plan",
    "validate"
  ]
}

dependency "eks" {
  config_path = "../eks"

  mock_outputs = {
    node_security_group_id = "sg-00000000000000000"
  }

  mock_outputs_allowed_terraform_commands = [
    "plan",
    "validate"
  ]
}

generate "kubernetes_provider" {
  path      = "kubernetes_override.tf"
  if_exists = "overwrite_terragrunt"
  contents  = file("${get_parent_terragrunt_dir()}/kubernetes_override.tf")
}

dependencies {
  paths = ["../network-policies"]
}

inputs = {
  vpc_id                 = dependency.vpc.outputs.vpc_id
  private_subnet_ids     = dependency.vpc.outputs.private_subnet_ids
  node_security_group_id = dependency.eks.outputs.node_security_group_id

  node_type               = "cache.t4g.small"
  node_count              = 2
  snapshot_retention_days = 7
  log_retention_days      = 30
}