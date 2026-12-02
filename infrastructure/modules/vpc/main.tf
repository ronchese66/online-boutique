resource "aws_vpc" "cluster_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "online-boutique-${var.environment}-vpc"
  }
}

resource "aws_subnet" "public_subnets" {
  for_each = var.public_subnets

  vpc_id                  = aws_vpc.cluster_vpc.id
  cidr_block              = each.value
  availability_zone       = each.key
  map_public_ip_on_launch = false

  tags = {
    Name                     = "online-boutique-${var.environment}-public-${each.key}"
    "kubernetes.io/role/elb" = "1"
  }
}

resource "aws_subnet" "private_subnets" {
  for_each = var.private_subnets

  vpc_id                  = aws_vpc.cluster_vpc.id
  cidr_block              = each.value
  availability_zone       = each.key
  map_public_ip_on_launch = false

  tags = {
    Name                              = "online-boutique-${var.environment}-private-${each.key}"
    "kubernetes.io/role/internal-elb" = "1"
    "karpenter.sh/discovery"          = "online-boutique-${var.environment}"
  }
}

resource "aws_internet_gateway" "public_gateway" {
  vpc_id = aws_vpc.cluster_vpc.id

  tags = {
    Name = "online-boutique-${var.environment}-igw"
  }
}

resource "aws_eip" "nat_address" {
  domain = "vpc"

  tags = {
    Name = "online-boutique-${var.environment}-nat-eip"
  }
}

resource "aws_nat_gateway" "egress_gateway" {
  allocation_id = aws_eip.nat_address.id
  subnet_id     = aws_subnet.public_subnets[var.nat_availability_zone].id

  depends_on = [aws_internet_gateway.public_gateway]

  tags = {
    Name = "online-boutique-${var.environment}-nat"
  }
}

resource "aws_route_table" "public_routes" {
  vpc_id = aws_vpc.cluster_vpc.id

  tags = {
    Name = "online-boutique-${var.environment}-public-rt"
  }
}

resource "aws_route_table" "private_routes" {
  vpc_id = aws_vpc.cluster_vpc.id

  tags = {
    Name = "online-boutique-${var.environment}-private-rt"
  }
}

resource "aws_route" "internet_route" {
  route_table_id         = aws_route_table.public_routes.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.public_gateway.id
}

resource "aws_route" "nat_route" {
  route_table_id         = aws_route_table.private_routes.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.egress_gateway.id
}

resource "aws_route_table_association" "public_associations" {
  for_each = aws_subnet.public_subnets

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public_routes.id
}

resource "aws_route_table_association" "private_associations" {
  for_each = aws_subnet.private_subnets

  subnet_id      = each.value.id
  route_table_id = aws_route_table.private_routes.id
}

resource "aws_vpc_endpoint" "s3_gateway_endpoint" {
  vpc_id            = aws_vpc.cluster_vpc.id
  service_name      = "com.amazonaws.us-east-1.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.private_routes.id]

  tags = {
    Name = "online-boutique-${var.environment}-s3-endpoint"
  }
}