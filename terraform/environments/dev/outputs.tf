output "load_balancer_id" {
  value       = module.loadbalancer.load_balancer_id
  description = "OCID of the load balancer."
}

output "instance_pool_id" {
  value       = module.compute.instance_pool_id
  description = "OCID of the instance pool."
}

output "lb_ip_addresses" {
  value       = module.loadbalancer.ip_addresses
  description = "Public IP addresses of the load balancer."
}
