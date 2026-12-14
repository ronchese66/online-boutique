output "oidc_provider_arn" {
  value = aws_iam_openid_connect_provider.github_provider.arn
}

output "application_role_arn" {
  value = aws_iam_role.application_pipeline_identity.arn
}

output "infrastructure_role_arns" {
  value = {
    for key, role in aws_iam_role.infrastructure_pipeline_identities :
    key => role.arn
  }
}