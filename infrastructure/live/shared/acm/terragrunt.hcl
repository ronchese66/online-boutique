include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/acm"
}

dependency "route53" {
  config_path = "../route53"
}

inputs = {
  domain_name               = "ronchese.pp.ua"
  subject_alternative_names = ["dev.ronchese.pp.ua"]
  zone_id                   = dependency.route53.outputs.zone_id
}