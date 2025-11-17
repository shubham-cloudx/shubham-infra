output "repository_id" {
  description = "The ID of the repository"
  value       = aws_codecommit_repository.main.repository_id
}

output "repository_arn" {
  description = "The ARN of the repository"
  value       = aws_codecommit_repository.main.arn
}

output "repository_name" {
  description = "The name of the repository"
  value       = aws_codecommit_repository.main.repository_name
}

output "clone_url_http" {
  description = "The URL to use for cloning the repository over HTTPS"
  value       = aws_codecommit_repository.main.clone_url_http
}

output "clone_url_ssh" {
  description = "The URL to use for cloning the repository over SSH"
  value       = aws_codecommit_repository.main.clone_url_ssh
}