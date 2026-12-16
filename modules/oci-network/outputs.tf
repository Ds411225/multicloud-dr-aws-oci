output "vcn_id" {
  description = "ID da VCN."
  value       = oci_core_vcn.this.id
}

output "nodes_subnet_id" {
  description = "Subnet dos nós do OKE."
  value       = oci_core_subnet.nodes.id
}

output "api_subnet_id" {
  description = "Subnet privada do endpoint da API do OKE."
  value       = oci_core_subnet.api.id
}

output "lb_subnet_id" {
  description = "Subnet pública dos load balancers."
  value       = oci_core_subnet.lb.id
}

output "ipsec_tunnel_public_ip" {
  description = "IP público do túnel do lado OCI (vira o Customer Gateway na AWS)."
  value       = data.oci_core_ipsec_connection_tunnels.aws.ip_sec_connection_tunnels[0].vpn_ip
}
