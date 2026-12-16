variable "bucket_name" {
  description = "Nome do bucket de backup (global)."
  type        = string
}

variable "kms_key_arn" {
  description = "Chave KMS do bucket."
  type        = string
}

variable "retention_days" {
  description = "Dias de retenção imutável (Object Lock) dos backups."
  type        = number
  default     = 14
}

variable "tags" {
  description = "Tags comuns."
  type        = map(string)
  default     = {}
}
