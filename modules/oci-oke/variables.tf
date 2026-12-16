variable "compartment_id" {
  description = "OCID do compartment."
  type        = string
}

variable "name" {
  description = "Nome do cluster OKE."
  type        = string
}

variable "kubernetes_version" {
  description = "Versão do Kubernetes (mesma linha do EKS)."
  type        = string
  default     = "v1.31.1"
}

variable "vcn_id" {
  description = "VCN do cluster."
  type        = string
}

variable "api_subnet_id" {
  description = "Subnet privada do endpoint da API."
  type        = string
}

variable "nodes_subnet_id" {
  description = "Subnet dos nós e pods."
  type        = string
}

variable "lb_subnet_id" {
  description = "Subnet dos load balancers."
  type        = string
}

variable "kms_key_id" {
  description = "Chave do OCI Vault para os secrets do cluster."
  type        = string
}

variable "node_shape" {
  description = "Shape dos nós."
  type        = string
  default     = "VM.Standard.E4.Flex"
}

variable "node_ocpus" {
  description = "OCPUs por nó."
  type        = number
  default     = 2
}

variable "node_memory_gbs" {
  description = "Memória por nó (GB)."
  type        = number
  default     = 16
}

variable "node_count" {
  description = "Nós em standby (pilot light). O runbook de failover escala na hora do DR."
  type        = number
  default     = 1
}

variable "node_image_id" {
  description = "OCID da imagem Oracle Linux para OKE."
  type        = string
}

variable "tags" {
  description = "Freeform tags comuns."
  type        = map(string)
  default     = {}
}
