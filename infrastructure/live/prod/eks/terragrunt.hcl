include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/eks"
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

inputs = {
  vpc_id              = dependency.vpc.outputs.vpc_id
  private_subnet_ids  = dependency.vpc.outputs.private_subnet_ids
  admin_principal_arn = get_env("EKS_ADMIN_PRINCIPAL_ARN")

  system_instance_type = "m7i-flex.large"
  system_node_count    = 2
  system_volume_size   = 50
  log_retention_days   = 30
}