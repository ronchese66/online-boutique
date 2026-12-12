variable "vpc_id" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "node_security_group_id" {
  type = string
}

variable "node_type" {
  type = string
}

variable "node_count" {
  type = number
}

variable "snapshot_retention_days" {
  type = number
}

variable "log_retention_days" {
  type = number
}