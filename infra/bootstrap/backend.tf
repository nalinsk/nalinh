# This stack creates the bucket it stores its own state in.
#
# On a first run the bucket does not exist yet, so comment this block out,
# run `terraform init` and `terraform apply` with local state, restore the
# block, then run `terraform init -migrate-state` to copy the state in.
#
# Locking uses an S3 lock file, so no DynamoDB table is needed.

terraform {
  backend "s3" {
    bucket       = "nalinh-com-tfstate"
    key          = "bootstrap/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
