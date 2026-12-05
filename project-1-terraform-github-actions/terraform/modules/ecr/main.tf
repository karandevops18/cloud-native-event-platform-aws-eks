
resource "aws_ecr_repository" "application" {
  for_each = var.environments

  name                 = "event-management-${each.key}"
  image_tag_mutability = "IMMUTABLE"

  # Allow Terraform to delete temporary environment repositories and images.
  force_delete = true

  image_scanning_configuration {
    scan_on_push = var.enable_image_scanning
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = merge(var.tags, {
    Name        = "event-management-${each.key}"
    Environment = each.key
    ManagedBy   = "Terraform"
  })
}

resource "aws_ecr_lifecycle_policy" "application" {
  for_each = aws_ecr_repository.application

  repository = each.value.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Expire untagged images older than seven days"

        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 7
        }

        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 2
        description  = "Retain the ten most recently pushed tagged images"

        selection = {
          tagStatus     = "tagged"
          tagPrefixList = ["backend-", "frontend-"]
          countType     = "imageCountMoreThan"
          countNumber   = 10
        }

        action = {
          type = "expire"
        }
      }
    ]
  })
}

resource "aws_ecr_repository" "cfn_demo" {
  name                 = "event-management-cfn-demo"
  image_tag_mutability = "IMMUTABLE"
  force_delete         = false

  image_scanning_configuration {
    scan_on_push = var.enable_image_scanning
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = merge(var.tags, {
    Name        = "event-management-cfn-demo"
    Environment = "cfn-demo"
    ManagedBy   = "Terraform"
    ConsumedBy  = "CloudFormation"
  })
}

resource "aws_ecr_lifecycle_policy" "cfn_demo" {
  repository = aws_ecr_repository.cfn_demo.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Expire untagged images older than seven days"

        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 7
        }

        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 2
        description  = "Retain the ten most recently pushed tagged images"

        selection = {
          tagStatus     = "tagged"
          tagPrefixList = ["backend-", "frontend-"]
          countType     = "imageCountMoreThan"
          countNumber   = 10
        }

        action = {
          type = "expire"
        }
      }
    ]
  })
}
