include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/external-secrets"
}

generate "helm_provider" {
  path      = "helm_override.tf"
  if_exists = "overwrite_terragrunt"
  contents  = file("${get_parent_terragrunt_dir()}/helm_override.tf")
}

dependency "eks" {
  config_path = "../eks"

  mock_outputs = {
    cluster_name = "online-boutique-prod"
  }

  mock_outputs_allowed_terraform_commands = [
    "plan",
    "validate"
  ]
}

inputs = {
  cluster_name  = dependency.eks.outputs.cluster_name
  replica_count = 2
}