terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.80"
    }
  }
}

# Lado AWS da VPN site-to-site com a OCI (IPsec, dois túneis, roteamento estático).
resource "aws_vpn_gateway" "this" {
  vpc_id = var.vpc_id
  tags   = merge(var.tags, { Name = "${var.name}-vgw" })
}

resource "aws_customer_gateway" "oci" {
  bgp_asn    = 31898
  ip_address = var.oci_tunnel_public_ip
  type       = "ipsec.1"
  tags       = merge(var.tags, { Name = "${var.name}-oci-cpe" })
}

resource "aws_vpn_connection" "oci" {
  vpn_gateway_id      = aws_vpn_gateway.this.id
  customer_gateway_id = aws_customer_gateway.oci.id
  type                = "ipsec.1"
  static_routes_only  = true
  tags                = merge(var.tags, { Name = "${var.name}-to-oci" })

  tunnel1_ike_versions                 = ["ikev2"]
  tunnel1_phase1_encryption_algorithms = ["AES256"]
  tunnel1_phase2_encryption_algorithms = ["AES256"]
  tunnel1_phase1_integrity_algorithms  = ["SHA2-256"]
  tunnel1_phase2_integrity_algorithms  = ["SHA2-256"]
  tunnel1_phase1_dh_group_numbers      = [14]
  tunnel1_phase2_dh_group_numbers      = [14]
  tunnel2_ike_versions                 = ["ikev2"]
  tunnel2_phase1_encryption_algorithms = ["AES256"]
  tunnel2_phase2_encryption_algorithms = ["AES256"]
  tunnel2_phase1_integrity_algorithms  = ["SHA2-256"]
  tunnel2_phase2_integrity_algorithms  = ["SHA2-256"]
  tunnel2_phase1_dh_group_numbers      = [14]
  tunnel2_phase2_dh_group_numbers      = [14]
}

resource "aws_vpn_connection_route" "oci" {
  vpn_connection_id      = aws_vpn_connection.oci.id
  destination_cidr_block = var.oci_cidr
}

resource "aws_route" "to_oci" {
  route_table_id         = var.route_table_id
  destination_cidr_block = var.oci_cidr
  gateway_id             = aws_vpn_gateway.this.id
}
