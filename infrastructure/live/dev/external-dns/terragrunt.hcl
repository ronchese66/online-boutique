include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/external-dns"
}

generate "helm_provider" {
  path      = "helm_override.tf"
  if_exists = "overwrite_terragrunt"
  contents  = file("${get_parent_terragrunt_dir()}/helm_override.tf")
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

dependency "route53" {
  config_path = "../../shared/route53"
}

inputs = {
  cluster_name = dependency.eks.outputs.cluster_name
  zone_id      = dependency.route53.outputs.zone_id
  domain_name  = "dev.ronchese.pp.ua"
}