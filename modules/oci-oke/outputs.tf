output "cluster_id" {
  description = "OCID do cluster OKE."
  value       = oci_containerengine_cluster.this.id
}

output "node_pool_id" {
  description = "Node pool (escalado no failover)."
  value       = oci_containerengine_node_pool.system.id
}
