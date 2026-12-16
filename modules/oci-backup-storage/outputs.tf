output "bucket_name" {
  description = "Bucket de backup na OCI."
  value       = oci_objectstorage_bucket.backup.name
}

output "s3_compat_endpoint" {
  description = "Endpoint compatível com S3 usado pelo Velero no OKE."
  value       = "https://${data.oci_objectstorage_namespace.this.namespace}.compat.objectstorage.${var.region}.oraclecloud.com"
}
