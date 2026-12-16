terraform {
  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "~> 6.20"
    }
  }
}

data "oci_core_services" "all" {
  filter {
    name   = "name"
    values = ["All .* Services In Oracle Services Network"]
    regex  = true
  }
}

resource "oci_core_vcn" "this" {
  compartment_id = var.compartment_id
  cidr_blocks    = [var.cidr]
  display_name   = "${var.name}-vcn"
  dns_label      = "drvcn"
  freeform_tags  = var.tags
}

resource "oci_core_nat_gateway" "this" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name}-nat"
  freeform_tags  = var.tags
}

resource "oci_core_service_gateway" "this" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name}-sgw"
  freeform_tags  = var.tags

  services {
    service_id = data.oci_core_services.all.services[0].id
  }
}

resource "oci_core_internet_gateway" "this" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name}-igw"
  freeform_tags  = var.tags
}

# DRG: o ponto onde a VPN IPsec com a AWS termina.
resource "oci_core_drg" "this" {
  compartment_id = var.compartment_id
  display_name   = "${var.name}-drg"
  freeform_tags  = var.tags
}

resource "oci_core_drg_attachment" "vcn" {
  drg_id        = oci_core_drg.this.id
  display_name  = "${var.name}-drg-vcn"
  freeform_tags = var.tags

  network_details {
    id   = oci_core_vcn.this.id
    type = "VCN"
  }
}

resource "oci_core_route_table" "private" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name}-private-rt"
  freeform_tags  = var.tags

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_nat_gateway.this.id
  }

  route_rules {
    destination       = data.oci_core_services.all.services[0].cidr_block
    destination_type  = "SERVICE_CIDR_BLOCK"
    network_entity_id = oci_core_service_gateway.this.id
  }

  route_rules {
    destination       = var.aws_cidr
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_drg.this.id
  }
}

resource "oci_core_route_table" "public" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name}-public-rt"
  freeform_tags  = var.tags

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.this.id
  }
}

resource "oci_core_security_list" "private" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name}-private-sl"
  freeform_tags  = var.tags

  egress_security_rules {
    destination = "0.0.0.0/0"
    protocol    = "all"
  }

  ingress_security_rules {
    source   = var.cidr
    protocol = "all"
  }

  ingress_security_rules {
    source   = var.aws_cidr
    protocol = "6"
    tcp_options {
      min = 443
      max = 443
    }
  }
}

resource "oci_core_security_list" "public" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name}-public-sl"
  freeform_tags  = var.tags

  egress_security_rules {
    destination = var.cidr
    protocol    = "6"
  }

  ingress_security_rules {
    source   = "0.0.0.0/0"
    protocol = "6"
    tcp_options {
      min = 443
      max = 443
    }
  }
}

resource "oci_core_subnet" "nodes" {
  compartment_id             = var.compartment_id
  vcn_id                     = oci_core_vcn.this.id
  cidr_block                 = cidrsubnet(var.cidr, 4, 0)
  display_name               = "${var.name}-nodes"
  dns_label                  = "nodes"
  prohibit_public_ip_on_vnic = true
  route_table_id             = oci_core_route_table.private.id
  security_list_ids          = [oci_core_security_list.private.id]
  freeform_tags              = var.tags
}

resource "oci_core_subnet" "api" {
  compartment_id             = var.compartment_id
  vcn_id                     = oci_core_vcn.this.id
  cidr_block                 = cidrsubnet(var.cidr, 8, 100)
  display_name               = "${var.name}-k8s-api"
  dns_label                  = "api"
  prohibit_public_ip_on_vnic = true
  route_table_id             = oci_core_route_table.private.id
  security_list_ids          = [oci_core_security_list.private.id]
  freeform_tags              = var.tags
}

resource "oci_core_subnet" "lb" {
  compartment_id    = var.compartment_id
  vcn_id            = oci_core_vcn.this.id
  cidr_block        = cidrsubnet(var.cidr, 8, 200)
  display_name      = "${var.name}-lb"
  dns_label         = "lb"
  route_table_id    = oci_core_route_table.public.id
  security_list_ids = [oci_core_security_list.public.id]
  freeform_tags     = var.tags
}

# Lado OCI da VPN: o CPE é o túnel da AWS; a chave pré-compartilhada vem do output da AWS.
resource "oci_core_cpe" "aws" {
  compartment_id = var.compartment_id
  ip_address     = var.aws_tunnel_public_ip
  display_name   = "${var.name}-aws-vgw"
  freeform_tags  = var.tags
}

resource "oci_core_ipsec" "aws" {
  compartment_id = var.compartment_id
  cpe_id         = oci_core_cpe.aws.id
  drg_id         = oci_core_drg.this.id
  static_routes  = [var.aws_cidr]
  display_name   = "${var.name}-to-aws"
  freeform_tags  = var.tags
}

data "oci_core_ipsec_connection_tunnels" "aws" {
  ipsec_id = oci_core_ipsec.aws.id
}

resource "oci_core_ipsec_connection_tunnel_management" "primary" {
  ipsec_id      = oci_core_ipsec.aws.id
  tunnel_id     = data.oci_core_ipsec_connection_tunnels.aws.ip_sec_connection_tunnels[0].id
  routing       = "STATIC"
  ike_version   = "V2"
  shared_secret = var.aws_tunnel_psk
  display_name  = "${var.name}-tunnel-1"
}
