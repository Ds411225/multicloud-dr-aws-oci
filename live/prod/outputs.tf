output "aws_vpn_tunnel_ip" {
  description = "Use este valor em aws_vpn_tunnel_ip na segunda aplicação (fecha a VPN)."
  value       = module.aws_vpn.tunnel1_address
}

output "aws_backup_bucket" {
  description = "Bucket de backup na AWS."
  value       = module.aws_backup.bucket_name
}

output "oci_backup_bucket" {
  description = "Bucket de backup na OCI."
  value       = module.oci_backup.bucket_name
}

output "oci_s3_compat_endpoint" {
  description = "Endpoint S3-compatível da OCI para o Velero e para a replicação."
  value       = module.oci_backup.s3_compat_endpoint
}

output "eks_cluster" {
  description = "Cluster primário."
  value       = module.aws_eks.cluster_name
}

output "oke_cluster_id" {
  description = "Cluster secundário."
  value       = module.oci_oke.cluster_id
}
