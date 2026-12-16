output "cluster_name" {
  description = "Nome do cluster."
  value       = aws_eks_cluster.this.name
}

output "cluster_endpoint" {
  description = "Endpoint privado da API."
  value       = aws_eks_cluster.this.endpoint
}

output "velero_role_arn" {
  description = "Role do Velero (Pod Identity)."
  value       = aws_iam_role.velero.arn
}
