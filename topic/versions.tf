terraform {
  required_version = "~> 1.17"

  required_providers {
    confluent = {
      source  = "confluentinc/confluent"
      version = "2.97.0"
    }
    # This module creates nothing in AWS. The caller's provider block reads the
    # domain's keys from SSM, and pinning the version here lets Dependabot see it.
    # tflint-ignore: terraform_unused_required_providers
    aws = {
      source  = "hashicorp/aws"
      version = "6.75.0"
    }
  }
}
