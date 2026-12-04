output "instance_pool_id" {
  value       = oci_core_instance_pool.this.id
  description = "OCID of the instance pool."
}

output "autoscaling_id" {
  value       = oci_autoscaling_auto_scaling_configuration.this.id
  description = "OCID of the autoscaling configuration."
}
