output "load_balancer_id" {
  value       = oci_load_balancer_load_balancer.this.id
  description = "OCID of the load balancer."
}

output "backend_set_name" {
  value       = oci_load_balancer_backend_set.web.name
  description = "Name of the web backend set."
}

output "ip_addresses" {
  value       = oci_load_balancer_load_balancer.this.ip_addresses
  description = "Public IP addresses of the load balancer."
}
