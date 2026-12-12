resource "aws_elasticache_user" "cartservice_user" {
  user_id       = "online-boutique-${var.environment}-cartservice"
  user_name     = "cartservice"
  engine        = local.engine
  access_string = "on ~* +@all -@dangerous"

  passwords_wo = [
    jsondecode(ephemeral.aws_secretsmanager_secret_version.redis_credentials_reader.secret_string).password
  ]

  passwords_wo_version = local.credentials_version
}

resource "aws_elasticache_user_group" "cache_user_group" {
  user_group_id = "online-boutique-${var.environment}-cache"
  engine        = local.engine

  user_ids = [
    aws_elasticache_user.cartservice_user.user_id
  ]
}