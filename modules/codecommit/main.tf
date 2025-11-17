resource "aws_codecommit_repository" "main" {
  repository_name = var.repository_name
  description     = var.description

  tags = merge(var.tags, {
    Name = var.repository_name
    Type = "CodeCommitRepository"
  })
}

resource "aws_codecommit_trigger" "main" {
  count = length(var.triggers)

  repository_name = aws_codecommit_repository.main.repository_name

  trigger {
    name            = var.triggers[count.index].name
    events          = var.triggers[count.index].events
    destination_arn = var.triggers[count.index].destination_arn
    branches        = var.triggers[count.index].branches
    custom_data     = var.triggers[count.index].custom_data
  }
}