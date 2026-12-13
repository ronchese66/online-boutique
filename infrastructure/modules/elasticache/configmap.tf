resource "kubernetes_config_map_v1" "redis_connection_config" {
  metadata {
    name      = "redis-connection"
    namespace = "online-boutique"
  }

  data = {
    REDIS_HOST = aws_elasticache_replication_group.application_cache.primary_endpoint_address
    REDIS_PORT = tostring(aws_elasticache_replication_group.application_cache.port)
  }
}