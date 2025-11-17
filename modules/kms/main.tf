# KMS Module for Encryption Keys

# KMS Key for general encryption
resource "aws_kms_key" "main" {
  description              = var.description
  key_usage                = var.key_usage
  customer_master_key_spec = var.customer_master_key_spec
  key_spec                 = var.key_spec
  origin                   = var.origin
  multi_region            = var.multi_region

  deletion_window_in_days = var.deletion_window_in_days
  is_enabled             = var.is_enabled
  enable_key_rotation    = var.enable_key_rotation

  policy = var.key_policy != "" ? var.key_policy : data.aws_iam_policy_document.kms_key_policy.json

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-kms-key"
    Type = "KMSKey"
  })
}

# KMS Key Alias
resource "aws_kms_alias" "main" {
  name          = "alias/${var.name_prefix}-key"
  target_key_id = aws_kms_key.main.key_id
}

# Default KMS Key Policy
data "aws_iam_policy_document" "kms_key_policy" {
  statement {
    sid    = "Enable IAM User Permissions"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }

    actions   = ["kms:*"]
    resources = ["*"]
  }

  dynamic "statement" {
    for_each = var.enable_cross_account_access ? [1] : []
    content {
      sid    = "Allow cross-account access"
      effect = "Allow"

      principals {
        type        = "AWS"
        identifiers = var.cross_account_principals
      }

      actions = [
        "kms:Decrypt",
        "kms:GenerateDataKey",
        "kms:GenerateDataKeyWithoutPlaintext",
        "kms:ReEncrypt*",
        "kms:CreateGrant",
        "kms:DescribeKey"
      ]

      resources = ["*"]

      condition {
        test     = "StringEquals"
        variable = "kms:ViaService"
        values   = formatlist("s3.%s.amazonaws.com", var.allowed_regions)
      }
    }
  }

  dynamic "statement" {
    for_each = var.enable_cloudtrail_access ? [1] : []
    content {
      sid    = "Allow CloudTrail to encrypt logs"
      effect = "Allow"

      principals {
        type        = "Service"
        identifiers = ["cloudtrail.amazonaws.com"]
      }

      actions = [
        "kms:GenerateDataKey*",
        "kms:DescribeKey",
        "kms:Encrypt",
        "kms:ReEncrypt*",
        "kms:Decrypt"
      ]

      resources = ["*"]

      condition {
        test     = "StringEquals"
        variable = "aws:SourceArn"
        values   = var.cloudtrail_arns
      }
    }
  }

  dynamic "statement" {
    for_each = var.enable_cloudwatch_access ? [1] : []
    content {
      sid    = "Allow CloudWatch Logs"
      effect = "Allow"

      principals {
        type        = "Service"
        identifiers = ["logs.${data.aws_region.current.name}.amazonaws.com"]
      }

      actions = [
        "kms:Encrypt",
        "kms:Decrypt",
        "kms:ReEncrypt*",
        "kms:GenerateDataKey*",
        "kms:DescribeKey"
      ]

      resources = ["*"]

      condition {
        test     = "ArnLike"
        variable = "kms:EncryptionContext:aws:logs:arn"
        values   = ["arn:aws:logs:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:*"]
      }
    }
  }

  dynamic "statement" {
    for_each = var.enable_s3_access ? [1] : []
    content {
      sid    = "Allow S3 service"
      effect = "Allow"

      principals {
        type        = "Service"
        identifiers = ["s3.amazonaws.com"]
      }

      actions = [
        "kms:Encrypt",
        "kms:Decrypt",
        "kms:ReEncrypt*",
        "kms:GenerateDataKey*",
        "kms:DescribeKey"
      ]

      resources = ["*"]

      condition {
        test     = "StringEquals"
        variable = "kms:ViaService"
        values   = formatlist("s3.%s.amazonaws.com", var.allowed_regions)
      }
    }
  }

  dynamic "statement" {
    for_each = var.additional_policy_statements
    content {
      sid    = lookup(statement.value, "sid", null)
      effect = statement.value.effect

      dynamic "principals" {
        for_each = lookup(statement.value, "principals", [])
        content {
          type        = principals.value.type
          identifiers = principals.value.identifiers
        }
      }

      actions   = statement.value.actions
      resources = statement.value.resources

      dynamic "condition" {
        for_each = lookup(statement.value, "condition", [])
        content {
          test     = condition.value.test
          variable = condition.value.variable
          values   = condition.value.values
        }
      }
    }
  }
}

# Data sources
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# Additional KMS keys for specific services
resource "aws_kms_key" "s3" {
  count = var.create_s3_key ? 1 : 0

  description         = "${var.description} - S3"
  deletion_window_in_days = var.deletion_window_in_days
  is_enabled         = var.is_enabled
  enable_key_rotation = var.enable_key_rotation

  policy = data.aws_iam_policy_document.s3_key_policy[0].json

  tags = merge(var.tags, {
    Name    = "${var.name_prefix}-s3-kms-key"
    Type    = "KMSKey"
    Service = "S3"
  })
}

resource "aws_kms_alias" "s3" {
  count = var.create_s3_key ? 1 : 0

  name          = "alias/${var.name_prefix}-s3-key"
  target_key_id = aws_kms_key.s3[0].key_id
}

data "aws_iam_policy_document" "s3_key_policy" {
  count = var.create_s3_key ? 1 : 0

  statement {
    sid    = "Enable IAM User Permissions"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }

    actions   = ["kms:*"]
    resources = ["*"]
  }

  statement {
    sid    = "Allow S3 Service"
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["s3.amazonaws.com"]
    }

    actions = [
      "kms:Decrypt",
      "kms:GenerateDataKey",
      "kms:GenerateDataKeyWithoutPlaintext",
      "kms:ReEncrypt*",
      "kms:CreateGrant",
      "kms:DescribeKey"
    ]

    resources = ["*"]
  }
}

# CloudWatch KMS Key
resource "aws_kms_key" "cloudwatch" {
  count = var.create_cloudwatch_key ? 1 : 0

  description         = "${var.description} - CloudWatch"
  deletion_window_in_days = var.deletion_window_in_days
  is_enabled         = var.is_enabled
  enable_key_rotation = var.enable_key_rotation

  policy = data.aws_iam_policy_document.cloudwatch_key_policy[0].json

  tags = merge(var.tags, {
    Name    = "${var.name_prefix}-cloudwatch-kms-key"
    Type    = "KMSKey"
    Service = "CloudWatch"
  })
}

resource "aws_kms_alias" "cloudwatch" {
  count = var.create_cloudwatch_key ? 1 : 0

  name          = "alias/${var.name_prefix}-cloudwatch-key"
  target_key_id = aws_kms_key.cloudwatch[0].key_id
}

data "aws_iam_policy_document" "cloudwatch_key_policy" {
  count = var.create_cloudwatch_key ? 1 : 0

  statement {
    sid    = "Enable IAM User Permissions"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }

    actions   = ["kms:*"]
    resources = ["*"]
  }

  statement {
    sid    = "Allow CloudWatch Logs"
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["logs.${data.aws_region.current.name}.amazonaws.com"]
    }

    actions = [
      "kms:Encrypt",
      "kms:Decrypt",
      "kms:ReEncrypt*",
      "kms:GenerateDataKey*",
      "kms:DescribeKey"
    ]

    resources = ["*"]

    condition {
      test     = "ArnLike"
      variable = "kms:EncryptionContext:aws:logs:arn"
      values   = ["arn:aws:logs:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:*"]
    }
  }
}