variable "zone_id" {
  description = "Hosted zone do Route 53."
  type        = string
}

variable "record_name" {
  description = "Nome público da aplicação (ex.: app.exemplo.com.br)."
  type        = string
}

variable "primary_endpoint" {
  description = "Hostname do load balancer na AWS (primário)."
  type        = string
}

variable "secondary_endpoint" {
  description = "Hostname do load balancer na OCI (secundário)."
  type        = string
}

variable "health_path" {
  description = "Caminho do health check."
  type        = string
  default     = "/healthz"
}

variable "alarm_topic_arns" {
  description = "Tópicos SNS avisados quando o primário cai."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags comuns."
  type        = map(string)
  default     = {}
}
