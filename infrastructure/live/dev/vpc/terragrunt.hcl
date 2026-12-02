include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/vpc"
}

inputs = {
  vpc_cidr = "10.10.0.0/16"

  public_subnets = {
    "us-east-1a" = "10.10.0.0/24"
    "us-east-1b" = "10.10.1.0/24"
  }

  private_subnets = {
    "us-east-1a" = "10.10.16.0/20"
    "us-east-1b" = "10.10.32.0/20"
  }

  nat_availability_zone = "us-east-1a"
}