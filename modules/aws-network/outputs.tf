output "vpc_id" {
  description = "ID da VPC."
  value       = aws_vpc.this.id
}

output "private_subnet_ids" {
  description = "Subnets privadas (nós do EKS)."
  value       = aws_subnet.private[*].id
}

output "private_route_table_id" {
  description = "Tabela de rotas privada (recebe a rota para a OCI pela VPN)."
  value       = aws_route_table.private.id
}
