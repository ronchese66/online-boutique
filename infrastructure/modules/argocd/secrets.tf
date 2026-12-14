locals {
  credentials_version = 1
}

resource "aws_secretsmanager_secret" "argocd_credentials" {
  name                    = "online-boutique/${var.environment}/argocd"
  recovery_window_in_days = 7
}

ephemeral "aws_secretsmanager_random_password" "argocd_passwords" {
  for_each = toset(["admin", "readonly"])

  password_length            = 32
  exclude_punctuation        = false
  require_each_included_type = true
}

resource "aws_secretsmanager_secret_version" "argocd_credentials_version" {
  secret_id = aws_secretsmanager_secret.argocd_credentials.id

  secret_string_wo = jsonencode({
    admin_password    = ephemeral.aws_secretsmanager_random_password.argocd_passwords["admin"].random_password
    readonly_password = ephemeral.aws_secretsmanager_random_password.argocd_passwords["readonly"].random_password
  })

  secret_string_wo_version = local.credentials_version
}