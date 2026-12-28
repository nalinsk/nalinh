locals {
  www_domain_name = "www.${var.domain_name}"
  domain_names    = [var.domain_name, local.www_domain_name]
}
