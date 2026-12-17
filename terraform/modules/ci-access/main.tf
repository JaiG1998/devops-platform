data "aws_iam_policy_document" "github_assume_role_plan" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:oidc-provider/token.actions.githubusercontent.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "repo:${var.github_org}/${var.github_repo}:pull_request",
        "repo:${var.github_org}/${var.github_repo}:ref:refs/heads/main",
        "repo:${var.github_org}@*/${var.github_repo}@*:pull_request",
        "repo:${var.github_org}@*/${var.github_repo}@*:ref:refs/heads/main"
      ]
    }
  }
}

data "aws_iam_policy_document" "github_assume_role_push" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:oidc-provider/token.actions.githubusercontent.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:event"
      values   = ["push"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "repo:${var.github_org}/${var.github_repo}:ref:refs/heads/main",
        "repo:${var.github_org}@*/${var.github_repo}@*:ref:refs/heads/main"
      ]
    }
  }
}

data "aws_caller_identity" "current" {}

# OIDC Identity Provider (singleton per account/issuer URL)
resource "aws_iam_openid_connect_provider" "github" {
  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = ["6938fd4d98bab03faadb97b34396831e3780aea1"]
}

# IAM Plan Role
resource "aws_iam_role" "gha_plan" {
  name                 = "GitHubActionsTerraformPlanRole"
  assume_role_policy   = data.aws_iam_policy_document.github_assume_role_plan.json
  max_session_duration = 3600
  description          = "IAM role assumed by GitHub Actions for secure Terraform planning via OIDC"

  tags = {
    Environment = "CI"
    ManagedBy   = "Terraform"
  }
}

# Attach Policies (e.g., Read-only access + backend state access)
resource "aws_iam_role_policy_attachment" "admin-access" {
  role       = aws_iam_role.gha_plan.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

# IAM Push Role for ECR image pushes (main branch only)
resource "aws_iam_role" "gha_push" {
  name                 = "GitHubActionsECRPushRole"
  assume_role_policy   = data.aws_iam_policy_document.github_assume_role_push.json
  max_session_duration = 3600
  description          = "IAM role assumed by GitHub Actions for secure ECR image pushes via OIDC - main branch only"

  tags = {
    Environment = "CI"
    ManagedBy   = "Terraform"
  }
}

# Scoped permission policy for ECR push operations
resource "aws_iam_policy" "ecr_push" {
  name        = "GitHubActionsECRPushPolicy"
  description = "Scoped ECR push permissions for GitHub Actions - main branch only"

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Sid      = "GetAuthorizationToken",
        Effect   = "Allow",
        Action   = ["ecr:GetAuthorizationToken"],
        Resource = "*"
      },
      {
        Sid    = "LayerUpload",
        Effect = "Allow",
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:InitiateLayerUpload"
        ],
        Resource = ["arn:aws:ecr:${var.region}:${data.aws_caller_identity.current.account_id}:repository/${var.github_repo}"]
      },
      {
        Sid      = "ImagePush",
        Effect   = "Allow",
        Action   = ["ecr:PutImage"],
        Resource = ["arn:aws:ecr:${var.region}:${data.aws_caller_identity.current.account_id}:repository/${var.github_repo}"]
      },
      {
        Sid      = "DenyImageDelete",
        Effect   = "Deny",
        Action   = ["ecr:BatchDeleteImage"],
        Resource = ["arn:aws:ecr:${var.region}:${data.aws_caller_identity.current.account_id}:repository/${var.github_repo}"],
        Condition = {
          "StringEquals" = {
            "ecr:DeleteTag" = "true"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ecr-push-attachment" {
  role       = aws_iam_role.gha_push.name
  policy_arn = aws_iam_policy.ecr_push.arn
}