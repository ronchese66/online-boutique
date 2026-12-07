include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/metrics-server"
}

generate "helm_provider" {
  path      = "helm_override.tf"
  if_exists = "overwrite_terragrunt"
  contents  = file("${get_parent_terragrunt_dir()}/helm_override.tf")
}

dependencies {
  paths = ["../eks"]
}

inputs = {
  replica_count = 1
}