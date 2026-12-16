variable "name" {
  description = "Prefixo dos recursos."
  type        = string
}

variable "cidr" {
  description = "CIDR da VPC. Não pode sobrepor o CIDR da VCN na OCI (a VPN liga as duas)."
  type        = string
}

variable "kms_key_arn" {
  description = "Chave KMS para criptografar os flow logs."
  type        = string
}

variable "tags" {
  description = "Tags comuns."
  type        = map(string)
  default     = {}
}
