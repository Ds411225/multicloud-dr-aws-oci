variable "compartment_id" {
  description = "OCID do compartment."
  type        = string
}

variable "name" {
  description = "Prefixo dos recursos."
  type        = string
}

variable "cidr" {
  description = "CIDR da VCN (não pode sobrepor a VPC da AWS)."
  type        = string
}

variable "aws_cidr" {
  description = "CIDR da VPC na AWS, roteado pelo DRG."
  type        = string
}

variable "aws_tunnel_public_ip" {
  description = "IP público do túnel 1 da VPN na AWS."
  type        = string
}

variable "aws_tunnel_psk" {
  description = "Chave pré-compartilhada do túnel 1 (output sensível do módulo aws-vpn)."
  type        = string
  sensitive   = true
}

variable "tags" {
  description = "Freeform tags comuns."
  type        = map(string)
  default     = {}
}
