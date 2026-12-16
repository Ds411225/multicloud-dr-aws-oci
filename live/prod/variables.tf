variable "aws_region" {
  description = "Região AWS (primária)."
  type        = string
  default     = "sa-east-1"
}

variable "oci_region" {
  description = "Região OCI (secundária)."
  type        = string
  default     = "sa-saopaulo-1"
}

variable "aws_cidr" {
  description = "CIDR da VPC na AWS."
  type        = string
  default     = "10.10.0.0/16"
}

variable "oci_cidr" {
  description = "CIDR da VCN na OCI (não pode sobrepor a AWS)."
  type        = string
  default     = "10.20.0.0/16"
}

variable "oci_compartment_id" {
  description = "OCID do compartment na OCI."
  type        = string
}

variable "oci_kms_key_id" {
  description = "OCID da chave no OCI Vault (bucket e secrets do OKE)."
  type        = string
}

variable "oci_node_image_id" {
  description = "OCID da imagem dos nós do OKE."
  type        = string
}

variable "oci_standby_nodes" {
  description = "Nós do OKE em standby (pilot light). Escalados no failover."
  type        = number
  default     = 1
}

variable "aws_vpn_tunnel_ip" {
  description = "IP do túnel 1 da VPN na AWS. Na primeira aplicação use um placeholder; depois o output aws_vpn_tunnel_ip."
  type        = string
  default     = "203.0.113.10"
}

variable "backup_retention_days" {
  description = "Retenção imutável dos backups nas duas nuvens."
  type        = number
  default     = 14
}

variable "route53_zone_id" {
  description = "Hosted zone pública."
  type        = string
}

variable "app_hostname" {
  description = "Nome público da aplicação."
  type        = string
}

variable "aws_lb_hostname" {
  description = "Hostname do load balancer da aplicação no EKS."
  type        = string
}

variable "oci_lb_hostname" {
  description = "Hostname do load balancer da aplicação no OKE."
  type        = string
}

variable "alarm_topic_arns" {
  description = "Tópicos SNS do on-call."
  type        = list(string)
  default     = []
}
