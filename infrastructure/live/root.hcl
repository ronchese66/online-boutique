locals {
  region     = "us-east-1"
  account_id = get_aws_account_id()
}

remote_state {
  backend = "s3"

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }

  config = {
    bucket       = "online-boutique-${local.account_id}-tfstate"
    key          = "${path_relative_to_include()}/terraform.tfstate"
    region       = local.region
    encrypt      = true
    use_lockfile = true

    s3_bucket_tags = {
      Project     = "online-boutique"
      Environment = "shared"
      Owner       = "ronchese"
      ManagedBy   = "Terragrunt"
    }
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = file("${get_parent_terragrunt_dir()}/provider.tf")
}

inputs = {
  environment = split("/", path_relative_to_include())[0]
}