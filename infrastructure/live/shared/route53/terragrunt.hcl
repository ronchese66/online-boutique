include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/route53"
}

inputs = {
  domain_name = "ronchese.pp.ua"
}