variable "vpc_id" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "admin_principal_arn" {
  type = string
}

variable "system_instance_type" {
  type = string
}

variable "system_node_count" {
  type = number
}

variable "system_volume_size" {
  type = number
}

variable "log_retention_days" {
  type = number
}