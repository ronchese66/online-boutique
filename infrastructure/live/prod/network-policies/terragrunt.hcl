include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/network-policies"
}

locals {
  vpc_inputs = read_terragrunt_config("../vpc/terragrunt.hcl").inputs
}

generate "kubernetes_provider" {
  path      = "kubernetes_override.tf"
  if_exists = "overwrite_terragrunt"
  contents  = file("${get_parent_terragrunt_dir()}/kubernetes_override.tf")
}

dependencies {
  paths = ["../vpc", "../eks"]
}

inputs = {
  public_subnet_cidrs  = values(local.vpc_inputs.public_subnets)
  private_subnet_cidrs = values(local.vpc_inputs.private_subnets)
}