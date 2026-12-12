output "replication_group_id" {
  value = aws_elasticache_replication_group.application_cache.id
}

output "primary_endpoint" {
  value = aws_elasticache_replication_group.application_cache.primary_endpoint_address
}

output "port" {
  value = aws_elasticache_replication_group.application_cache.port
}

output "secret_name" {
  value = aws_secretsmanager_secret.redis_credentials.name
}