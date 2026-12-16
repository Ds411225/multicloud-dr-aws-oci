locals {
  name = "shop-dr"
  tags = {
    project     = "multicloud-dr"
    environment = "prod"
    owner       = "platform-team"
    managed-by  = "terraform"
  }
}

data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "kms" {
  statement {
    sid       = "AccountAdmin"
    actions   = ["kms:*"]
    resources = ["*"]
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
  }
  statement {
    sid       = "CloudWatchLogs"
    actions   = ["kms:Encrypt*", "kms:Decrypt*", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:Describe*"]
    resources = ["*"]
    principals {
      type        = "Service"
      identifiers = ["logs.${var.aws_region}.amazonaws.com"]
    }
  }
}

resource "aws_kms_key" "platform" {
  description             = "Chave da plataforma ${local.name} (EKS, logs, backups)"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  policy                  = data.aws_iam_policy_document.kms.json
}

resource "aws_kms_alias" "platform" {
  name          = "alias/${local.name}"
  target_key_id = aws_kms_key.platform.key_id
}

# ---------- AWS (primária) ----------
module "aws_network" {
  source      = "../../modules/aws-network"
  name        = local.name
  cidr        = var.aws_cidr
  kms_key_arn = aws_kms_key.platform.arn
  tags        = local.tags
}

module "aws_backup" {
  source         = "../../modules/aws-backup-storage"
  bucket_name    = "${local.name}-velero-${data.aws_caller_identity.current.account_id}"
  kms_key_arn    = aws_kms_key.platform.arn
  retention_days = var.backup_retention_days
  tags           = local.tags
}

module "aws_eks" {
  source            = "../../modules/aws-eks"
  name              = "${local.name}-aws"
  subnet_ids        = module.aws_network.private_subnet_ids
  kms_key_arn       = aws_kms_key.platform.arn
  backup_bucket_arn = module.aws_backup.bucket_arn
  tags              = local.tags
}

# ---------- OCI (secundária, pilot light) ----------
module "oci_network" {
  source               = "../../modules/oci-network"
  compartment_id       = var.oci_compartment_id
  name                 = local.name
  cidr                 = var.oci_cidr
  aws_cidr             = var.aws_cidr
  aws_tunnel_public_ip = var.aws_vpn_tunnel_ip
  aws_tunnel_psk       = module.aws_vpn.tunnel1_preshared_key
  tags                 = local.tags
}

module "oci_backup" {
  source         = "../../modules/oci-backup-storage"
  compartment_id = var.oci_compartment_id
  bucket_name    = "${local.name}-velero"
  kms_key_id     = var.oci_kms_key_id
  region         = var.oci_region
  retention_days = var.backup_retention_days
  tags           = local.tags
}

module "oci_oke" {
  source          = "../../modules/oci-oke"
  compartment_id  = var.oci_compartment_id
  name            = "${local.name}-oci"
  vcn_id          = module.oci_network.vcn_id
  api_subnet_id   = module.oci_network.api_subnet_id
  nodes_subnet_id = module.oci_network.nodes_subnet_id
  lb_subnet_id    = module.oci_network.lb_subnet_id
  kms_key_id      = var.oci_kms_key_id
  node_image_id   = var.oci_node_image_id
  node_count      = var.oci_standby_nodes
  tags            = local.tags
}

# ---------- Interconexão e failover ----------
module "aws_vpn" {
  source               = "../../modules/aws-vpn"
  name                 = local.name
  vpc_id               = module.aws_network.vpc_id
  route_table_id       = module.aws_network.private_route_table_id
  oci_cidr             = var.oci_cidr
  oci_tunnel_public_ip = module.oci_network.ipsec_tunnel_public_ip
  tags                 = local.tags
}

module "dns_failover" {
  source             = "../../modules/aws-dns-failover"
  zone_id            = var.route53_zone_id
  record_name        = var.app_hostname
  primary_endpoint   = var.aws_lb_hostname
  secondary_endpoint = var.oci_lb_hostname
  alarm_topic_arns   = var.alarm_topic_arns
  tags               = local.tags
}
