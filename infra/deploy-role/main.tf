# The role GitHub Actions assumes to deploy the site.
#
# GitHub signs a short-lived OpenID Connect token for each workflow run and
# AWS STS exchanges it for temporary credentials, so the repository holds no
# access keys. The trust policy decides which runs qualify, and the
# permissions policy covers the two things a deploy does: sync files to the
# site bucket and invalidate the distribution.

# The bucket and distribution come from the site stack's outputs.
data "terraform_remote_state" "site" {
  backend = "s3"

  config = {
    bucket = "nalinh-com-tfstate"
    key    = "site/terraform.tfstate"
    region = "us-east-1"
  }
}

data "aws_s3_bucket" "site" {
  bucket = data.terraform_remote_state.site.outputs.site_bucket
}

data "aws_cloudfront_distribution" "site" {
  id = data.terraform_remote_state.site.outputs.distribution_id
}

# An account can hold one provider per issuer URL, and this one is shared
# with other projects, so it is looked up here and not managed by this stack.
data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
}

locals {
  github_repository_path = "${var.github_owner}/${var.github_repository}"
  github_subject         = "repo:${var.github_owner}@${var.github_owner_id}/${var.github_repository}@${var.github_repository_id}:ref:refs/heads/${var.github_branch}"
}

data "aws_iam_policy_document" "trust" {
  statement {
    sid     = "GitHubActionsOnMainBranch"
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [data.aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    # An exact match on the subject, with no wildcard: pull requests, forks,
    # tags and other branches all present a different subject and are refused.
    #
    # GitHub puts the numeric account and repository IDs in the subject next
    # to the names. Names can be reused: if this account or repository were
    # renamed or deleted, someone else could register the old name. The IDs
    # cannot, so a look-alike repository would still be refused.
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = [local.github_subject]
    }
  }
}

resource "aws_iam_role" "deploy" {
  name                 = var.role_name
  description          = "Assumed by GitHub Actions in ${local.github_repository_path} to deploy the site"
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  max_session_duration = 3600
}

data "aws_iam_policy_document" "deploy" {
  statement {
    sid       = "ListSiteBucket"
    effect    = "Allow"
    actions   = ["s3:ListBucket"]
    resources = [data.aws_s3_bucket.site.arn]
  }

  statement {
    sid    = "SyncSiteFiles"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
    ]

    resources = ["${data.aws_s3_bucket.site.arn}/*"]
  }

  statement {
    sid    = "InvalidateSiteDistribution"
    effect = "Allow"

    actions = [
      "cloudfront:CreateInvalidation",
      "cloudfront:GetInvalidation",
    ]

    resources = [data.aws_cloudfront_distribution.site.arn]
  }
}

resource "aws_iam_role_policy" "deploy" {
  name   = "deploy-site"
  role   = aws_iam_role.deploy.id
  policy = data.aws_iam_policy_document.deploy.json
}
