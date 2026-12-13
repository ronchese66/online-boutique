include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/github-oidc"
}

dependencies {
  paths = ["../ecr"]
}

inputs = {
  github_repository = "ronchese66/online-boutique"

  build_services = [
    "frontend",
    "cartservice",
    "productcatalogservice"
  ]
}