variable "cluster_name" {
  type = string
}

variable "instance_profile_name" {
  type = string
}

variable "root_volume_size" {
  type = number
}

variable "nodepools" {
  type = map(object({
    capacity_types = list(string)
    cpu_limit      = string
    memory_limit   = string
  }))
}

variable "consolidate_after" {
  type = string
}