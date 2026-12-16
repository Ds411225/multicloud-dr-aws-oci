variable "compartment_id" {
  description = "OCID do compartment."
  type        = string
}

variable "bucket_name" {
  description = "Nome do bucket de backup na OCI."
  type        = string
}

variable "kms_key_id" {
  description = "Chave do OCI Vault para o bucket."
  type        = string
}

variable "retention_days" {
  description = "Retenção imutável dos backups."
  type        = number
  default     = 14
}

variable "tags" {
  description = "Freeform tags comuns."
  type        = map(string)
  default     = {}
}

variable "region" {
  description = "Região da OCI (para montar o endpoint S3-compatível)."
  type        = string
}
