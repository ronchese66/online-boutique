include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/argocd-bootstrap"
}

generate "kubernetes_provider" {
  path      = "kubernetes_override.tf"
  if_exists = "overwrite_terragrunt"
  contents  = file("${get_parent_terragrunt_dir()}/kubernetes_override.tf")
}

dependencies {
  paths = ["../argocd"]
}

inputs = {
  repository_url = "https://github.com/ronchese66/online-boutique.git"
}