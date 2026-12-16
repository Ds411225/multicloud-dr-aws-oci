variable "name" {
  description = "Prefixo dos recursos."
  type        = string
}

variable "vpc_id" {
  description = "VPC da AWS."
  type        = string
}

variable "route_table_id" {
  description = "Tabela de rotas privada que ganha a rota para a OCI."
  type        = string
}

variable "oci_cidr" {
  description = "CIDR da VCN na OCI."
  type        = string
}

variable "oci_tunnel_public_ip" {
  description = "IP público do túnel IPsec do lado OCI."
  type        = string
}

variable "tags" {
  description = "Tags comuns."
  type        = map(string)
  default     = {}
}
