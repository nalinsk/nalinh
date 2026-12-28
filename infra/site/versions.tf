terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  backend "s3" {
    bucket       = "nalinh-com-tfstate"
    key          = "site/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

# Everything lives in us-east-1. CloudFront only accepts certificates from
# that region, and keeping the bucket there too avoids a second provider.
provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = {
      Project   = "nalinh"
      Stack     = "site"
      ManagedBy = "terraform"
    }
  }
}
