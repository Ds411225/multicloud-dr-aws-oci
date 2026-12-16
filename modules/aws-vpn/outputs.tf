output "tunnel1_address" {
  description = "IP público do túnel 1 (vai para o CPE na OCI)."
  value       = aws_vpn_connection.oci.tunnel1_address
}

output "tunnel1_preshared_key" {
  description = "Chave pré-compartilhada do túnel 1."
  value       = aws_vpn_connection.oci.tunnel1_preshared_key
  sensitive   = true
}
