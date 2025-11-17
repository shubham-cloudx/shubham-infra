# IAM Module for Cross-Account Roles and Policies

# Cross-Account Role for CodePipeline
resource "aws_iam_role" "cross_account_role" {
  count = length(var.target_account_ids)

  name = "${var.name_prefix}-cross-account-role-${var.target_account_names[count.index]}"
  path = var.role_path

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = var.trusted_account_arns
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "sts:ExternalId" = var.external_id
          }
        }
      }
    ]
  })

  max_session_duration = var.max_session_duration

  tags = merge(var.tags, {
    Name        = "${var.name_prefix}-cross-account-role-${var.target_account_names[count.index]}"
    Type        = "CrossAccountRole"
    Environment = var.target_account_names[count.index]
    Purpose     = "CodePipeline Cross-Account Deployment"
  })
}

# Cross-Account Policy for Infrastructure Deployment
resource "aws_iam_policy" "cross_account_deployment" {
  count = length(var.target_account_ids)

  name        = "${var.name_prefix}-cross-account-deployment-${var.target_account_names[count.index]}"
  path        = var.policy_path
  description = "Policy for cross-account infrastructure deployment in ${var.target_account_names[count.index]}"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      [
        {
          Effect = "Allow"
          Action = [
            # EC2 permissions
            "ec2:*",
            # VPC permissions
            "ec2:CreateVpc",
            "ec2:DeleteVpc",
            "ec2:DescribeVpcs",
            "ec2:ModifyVpcAttribute",
            "ec2:CreateSubnet",
            "ec2:DeleteSubnet",
            "ec2:DescribeSubnets",
            "ec2:ModifySubnetAttribute",
            "ec2:CreateInternetGateway",
            "ec2:DeleteInternetGateway",
            "ec2:AttachInternetGateway",
            "ec2:DetachInternetGateway",
            "ec2:CreateNatGateway",
            "ec2:DeleteNatGateway",
            "ec2:DescribeNatGateways",
            "ec2:CreateRouteTable",
            "ec2:DeleteRouteTable",
            "ec2:DescribeRouteTables",
            "ec2:AssociateRouteTable",
            "ec2:DisassociateRouteTable",
            "ec2:CreateRoute",
            "ec2:DeleteRoute",
            "ec2:ReplaceRoute",
            "ec2:CreateSecurityGroup",
            "ec2:DeleteSecurityGroup",
            "ec2:DescribeSecurityGroups",
            "ec2:AuthorizeSecurityGroupIngress",
            "ec2:AuthorizeSecurityGroupEgress",
            "ec2:RevokeSecurityGroupIngress",
            "ec2:RevokeSecurityGroupEgress",
            # ELB permissions
            "elasticloadbalancing:*",
            # S3 permissions
            "s3:*",
            # IAM permissions (limited)
            "iam:GetRole",
            "iam:GetRolePolicy",
            "iam:GetPolicy",
            "iam:GetPolicyVersion",
            "iam:ListAttachedRolePolicies",
            "iam:ListRolePolicies",
            "iam:ListInstanceProfilesForRole",
            "iam:PassRole",
            # CloudWatch permissions
            "logs:*",
            "cloudwatch:*",
            # CloudTrail permissions
            "cloudtrail:*",
            # EventBridge permissions
            "events:*",
            # KMS permissions
            "kms:*",
            # Route53 permissions
            "route53:*",
            "route53resolver:*",
            # ACM permissions
            "acm:*",
            # CloudFormation permissions
            "cloudformation:*"
          ]
          Resource = "*"
        }
      ],
      var.additional_policy_statements
    )
  })

  tags = merge(var.tags, {
    Name        = "${var.name_prefix}-cross-account-deployment-${var.target_account_names[count.index]}"
    Type        = "IAMPolicy"
    Environment = var.target_account_names[count.index]
    Purpose     = "Cross-Account Deployment"
  })
}

# Attach policy to cross-account role
resource "aws_iam_role_policy_attachment" "cross_account_deployment" {
  count = length(var.target_account_ids)

  role       = aws_iam_role.cross_account_role[count.index].name
  policy_arn = aws_iam_policy.cross_account_deployment[count.index].arn
}

# CodePipeline Service Role
resource "aws_iam_role" "codepipeline_role" {
  name = "${var.name_prefix}-codepipeline-role"
  path = var.role_path

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "codepipeline.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = merge(var.tags, {
    Name    = "${var.name_prefix}-codepipeline-role"
    Type    = "ServiceRole"
    Service = "CodePipeline"
  })
}

# CodePipeline Service Policy
resource "aws_iam_policy" "codepipeline_policy" {
  name        = "${var.name_prefix}-codepipeline-policy"
  path        = var.policy_path
  description = "Policy for CodePipeline service role"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetBucketVersioning",
          "s3:GetObject",
          "s3:GetObjectVersion",
          "s3:PutObject"
        ]
        Resource = [
          var.artifacts_bucket_arn,
          "${var.artifacts_bucket_arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "codecommit:CancelUploadArchive",
          "codecommit:GetBranch",
          "codecommit:GetCommit",
          "codecommit:GetRepository",
          "codecommit:ListBranches",
          "codecommit:ListRepositories"
        ]
        Resource = var.codecommit_repository_arn
      },
      {
        Effect = "Allow"
        Action = [
          "codebuild:BatchGetBuilds",
          "codebuild:StartBuild"
        ]
        Resource = var.codebuild_project_arns
      },
      {
        Effect = "Allow"
        Action = [
          "sts:AssumeRole"
        ]
        Resource = aws_iam_role.cross_account_role[*].arn
      }
    ]
  })

  tags = merge(var.tags, {
    Name    = "${var.name_prefix}-codepipeline-policy"
    Type    = "IAMPolicy"
    Service = "CodePipeline"
  })
}

# Attach policy to CodePipeline role
resource "aws_iam_role_policy_attachment" "codepipeline_policy" {
  role       = aws_iam_role.codepipeline_role.name
  policy_arn = aws_iam_policy.codepipeline_policy.arn
}

# CodeBuild Service Role
resource "aws_iam_role" "codebuild_role" {
  name = "${var.name_prefix}-codebuild-role"
  path = var.role_path

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "codebuild.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = merge(var.tags, {
    Name    = "${var.name_prefix}-codebuild-role"
    Type    = "ServiceRole"
    Service = "CodeBuild"
  })
}

# CodeBuild Service Policy
resource "aws_iam_policy" "codebuild_policy" {
  name        = "${var.name_prefix}-codebuild-policy"
  path        = var.policy_path
  description = "Policy for CodeBuild service role"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetBucketVersioning",
          "s3:GetObject",
          "s3:GetObjectVersion",
          "s3:PutObject"
        ]
        Resource = [
          var.artifacts_bucket_arn,
          "${var.artifacts_bucket_arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "sts:AssumeRole"
        ]
        Resource = aws_iam_role.cross_account_role[*].arn
      }
    ]
  })

  tags = merge(var.tags, {
    Name    = "${var.name_prefix}-codebuild-policy"
    Type    = "IAMPolicy"
    Service = "CodeBuild"
  })
}

# Attach policy to CodeBuild role
resource "aws_iam_role_policy_attachment" "codebuild_policy" {
  role       = aws_iam_role.codebuild_role.name
  policy_arn = aws_iam_policy.codebuild_policy.arn
}

# EventBridge Role for CodePipeline
resource "aws_iam_role" "eventbridge_role" {
  count = var.create_eventbridge_role ? 1 : 0

  name = "${var.name_prefix}-eventbridge-role"
  path = var.role_path

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "events.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = merge(var.tags, {
    Name    = "${var.name_prefix}-eventbridge-role"
    Type    = "ServiceRole"
    Service = "EventBridge"
  })
}

# EventBridge Policy for CodePipeline
resource "aws_iam_policy" "eventbridge_policy" {
  count = var.create_eventbridge_role ? 1 : 0

  name        = "${var.name_prefix}-eventbridge-policy"
  path        = var.policy_path
  description = "Policy for EventBridge to trigger CodePipeline"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "codepipeline:StartPipelineExecution"
        ]
        Resource = var.codepipeline_arn
      }
    ]
  })

  tags = merge(var.tags, {
    Name    = "${var.name_prefix}-eventbridge-policy"
    Type    = "IAMPolicy"
    Service = "EventBridge"
  })
}

# Attach policy to EventBridge role
resource "aws_iam_role_policy_attachment" "eventbridge_policy" {
  count = var.create_eventbridge_role ? 1 : 0

  role       = aws_iam_role.eventbridge_role[0].name
  policy_arn = aws_iam_policy.eventbridge_policy[0].arn
}