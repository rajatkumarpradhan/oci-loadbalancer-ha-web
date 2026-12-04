output "vcn_id" {
  value       = oci_core_vcn.this.id
  description = "OCID of the VCN."
}

output "lb_subnet_id" {
  value       = oci_core_subnet.lb.id
  description = "OCID of the public load balancer subnet."
}

output "app_subnet_id" {
  value       = oci_core_subnet.app.id
  description = "OCID of the private application subnet."
}
