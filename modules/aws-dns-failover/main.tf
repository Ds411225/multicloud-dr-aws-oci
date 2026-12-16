terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.80"
    }
  }
}

# Health checks HTTPS nos dois lados. O Route 53 só manda tráfego para a OCI se a AWS falhar.
resource "aws_route53_health_check" "primary" {
  fqdn              = var.primary_endpoint
  port              = 443
  type              = "HTTPS"
  resource_path     = var.health_path
  request_interval  = 10
  failure_threshold = 3
  measure_latency   = true
  tags              = merge(var.tags, { Name = "${var.record_name}-aws" })
}

resource "aws_route53_health_check" "secondary" {
  fqdn              = var.secondary_endpoint
  port              = 443
  type              = "HTTPS"
  resource_path     = var.health_path
  request_interval  = 30
  failure_threshold = 3
  tags              = merge(var.tags, { Name = "${var.record_name}-oci" })
}

resource "aws_route53_record" "primary" {
  zone_id         = var.zone_id
  name            = var.record_name
  type            = "CNAME"
  ttl             = 30
  records         = [var.primary_endpoint]
  set_identifier  = "aws-primary"
  health_check_id = aws_route53_health_check.primary.id

  failover_routing_policy {
    type = "PRIMARY"
  }
}

resource "aws_route53_record" "secondary" {
  zone_id         = var.zone_id
  name            = var.record_name
  type            = "CNAME"
  ttl             = 30
  records         = [var.secondary_endpoint]
  set_identifier  = "oci-secondary"
  health_check_id = aws_route53_health_check.secondary.id

  failover_routing_policy {
    type = "SECONDARY"
  }
}

# Alarme quando o primário cai: é o gatilho do runbook de failover.
resource "aws_cloudwatch_metric_alarm" "primary_down" {
  alarm_name          = "${var.record_name}-primary-unhealthy"
  namespace           = "AWS/Route53"
  metric_name         = "HealthCheckStatus"
  statistic           = "Minimum"
  period              = 60
  evaluation_periods  = 2
  threshold           = 1
  comparison_operator = "LessThanThreshold"
  alarm_actions       = var.alarm_topic_arns
  dimensions          = { HealthCheckId = aws_route53_health_check.primary.id }
  tags                = var.tags
}
