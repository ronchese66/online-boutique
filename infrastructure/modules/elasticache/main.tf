resource "aws_cloudwatch_log_group" "cache_log_groups" {
  for_each = toset(["engine-log", "slow-log"])

  name              = "/aws/elasticache/online-boutique-${var.environment}/${each.key}"
  retention_in_days = var.log_retention_days
}

resource "aws_elasticache_replication_group" "application_cache" {
  replication_group_id = "online-boutique-${var.environment}-cache"
  description          = "Online Boutique shop cart storage"

  engine                     = local.engine
  engine_version             = local.engine_version
  auto_minor_version_upgrade = false

  node_type          = var.node_type
  num_cache_clusters = var.node_count
  cluster_mode       = "disabled"
  port               = 6379

  subnet_group_name  = aws_elasticache_subnet_group.cache_subnets.name
  security_group_ids = [aws_security_group.cache_security_group.id]
  user_group_ids     = [aws_elasticache_user_group.cache_user_group.user_group_id]

  automatic_failover_enabled = var.node_count > 1
  multi_az_enabled           = var.node_count > 1

  at_rest_encryption_enabled = true
  transit_encryption_enabled = true
  transit_encryption_mode    = "required"

  snapshot_retention_limit = var.snapshot_retention_days

  dynamic "log_delivery_configuration" {
    for_each = aws_cloudwatch_log_group.cache_log_groups

    content {
      destination      = log_delivery_configuration.value.name
      destination_type = "cloudwatch-logs"
      log_format       = "json"
      log_type         = log_delivery_configuration.key
    }
  }

  apply_immediately = true
}