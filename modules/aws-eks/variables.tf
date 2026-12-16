variable "name" {
  description = "Nome do cluster EKS."
  type        = string
}

variable "kubernetes_version" {
  description = "Versão do Kubernetes (mantenha igual à do OKE para o restore ser previsível)."
  type        = string
  default     = "1.31"
}

variable "subnet_ids" {
  description = "Subnets privadas."
  type        = list(string)
}

variable "instance_types" {
  description = "Tipos de instância dos nós."
  type        = list(string)
  default     = ["m6i.large"]
}

variable "node_count" {
  description = "Quantidade inicial de nós."
  type        = number
  default     = 3
}

variable "kms_key_arn" {
  description = "Chave KMS para secrets do etcd e logs."
  type        = string
}

variable "backup_bucket_arn" {
  description = "Bucket S3 onde o Velero grava os backups."
  type        = string
}

variable "tags" {
  description = "Tags comuns."
  type        = map(string)
  default     = {}
}
