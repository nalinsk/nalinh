variable "region" {
  description = "Region for the state bucket."
  type        = string
  default     = "us-east-1"
}

variable "state_bucket_name" {
  description = "Name of the bucket that holds Terraform state for every stack in this repository."
  type        = string
  default     = "nalinh-com-tfstate"
}
