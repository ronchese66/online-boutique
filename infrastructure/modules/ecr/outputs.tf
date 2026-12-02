output "repository_urls" {
  value = {
    for service, repository in aws_ecr_repository.service_repositories :
    service => repository.repository_url
  }
}