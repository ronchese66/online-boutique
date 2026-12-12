resource "aws_elasticache_subnet_group" "cache_subnets" {
  name       = "online-boutique-${var.environment}-cache"
  subnet_ids = var.private_subnet_ids
}

resource "aws_security_group" "cache_security_group" {
  name   = "online-boutique-${var.environment}-cache"
  vpc_id = var.vpc_id
}

resource "aws_vpc_security_group_ingress_rule" "cache_node_access" {
  security_group_id            = aws_security_group.cache_security_group.id
  referenced_security_group_id = var.node_security_group_id

  ip_protocol = "tcp"
  from_port   = 6379
  to_port     = 6379
}