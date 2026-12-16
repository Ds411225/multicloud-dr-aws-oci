terraform {
  required_version = ">= 1.9"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.80"
    }
    oci = {
      source  = "oracle/oci"
      version = "~> 6.20"
    }
  }

  # Estado remoto no S3 com lock nativo. Configuração passada no init (-backend-config).
  backend "s3" {}
}

provider "aws" {
  region = var.aws_region
  default_tags {
    tags = local.tags
  }
}

# Autenticação na OCI por variáveis de ambiente (TF_VAR / OCI_*) ou instance principal. Nada no código.
provider "oci" {
  region = var.oci_region
}
