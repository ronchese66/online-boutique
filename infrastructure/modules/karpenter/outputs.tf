output "instance_profile_name" {
  value = aws_iam_instance_profile.karpenter_node_profile.name
}