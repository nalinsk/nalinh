variable "github_owner" {
  description = "GitHub account that owns the repository allowed to assume the deploy role."
  type        = string
  default     = "nalinsk"
}

variable "github_owner_id" {
  description = "Numeric ID of the GitHub account. It stays the same if the account is renamed."
  type        = string
  default     = "47478838"
}

variable "github_repository" {
  description = "Name of the repository allowed to assume the deploy role."
  type        = string
  default     = "nalinh"
}

variable "github_repository_id" {
  description = "Numeric ID of the repository. A repository recreated under the same name gets a new ID."
  type        = string
  default     = "1515801981"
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
