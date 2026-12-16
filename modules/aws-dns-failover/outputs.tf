output "primary_health_check_id" {
  description = "Health check da AWS."
  value       = aws_route53_health_check.primary.id
}
