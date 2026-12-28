variable "github_repository" {
  description = "Repository allowed to assume the deploy role, as owner/name."
  type        = string
  default     = "nalinsk/nalinh"
}

variable "github_branch" {
  description = "Only workflow runs on this branch can assume the deploy role."
  type        = string
  default     = "main"
}

variable "role_name" {
  description = "Name of the IAM role that GitHub Actions assumes to deploy the site."
  type        = string
  default     = "nalinh-github-deploy"
}
