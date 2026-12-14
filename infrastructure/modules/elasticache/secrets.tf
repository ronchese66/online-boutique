locals {
  credentials_version = 1
}

resource "aws_secretsmanager_secret" "redis_credentials" {
  name                    = "online-boutique/${var.environment}/redis"
  recovery_window_in_days = 7
}

ephemeral "aws_secretsmanager_random_password" "redis_password" {
  password_length            = 32
  exclude_punctuation        = true
  require_each_included_type = true
}

resource "aws_secretsmanager_secret_version" "redis_credentials_version" {
  secret_id = aws_secretsmanager_secret.redis_credentials.id

  secret_string_wo = jsonencode({
    username = "cartservice"
    password = ephemeral.aws_secretsmanager_random_password.redis_password.random_password
  })

  secret_string_wo_version = local.credentials_version
}

ephemeral "aws_secretsmanager_secret_version" "redis_credentials_reader" {
  secret_id  = aws_secretsmanager_secret.redis_credentials.id
  version_id = aws_secretsmanager_secret_version.redis_credentials_version.version_id
}