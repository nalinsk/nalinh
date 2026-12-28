variable "domain_name" {
  description = "Apex domain of the site. The Route 53 hosted zone for it must already exist."
  type        = string
  default     = "nalinh.com"
}

variable "site_bucket_name" {
  description = "Name of the private bucket that holds the site files."
  type        = string
  default     = "nalinh-com-site"
}
