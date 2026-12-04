module "network" {
  source = "../../modules/network"

  compartment_ocid = var.compartment_ocid
  name_prefix      = var.name_prefix
  freeform_tags    = var.freeform_tags
}

module "loadbalancer" {
  source = "../../modules/loadbalancer"

  compartment_ocid = var.compartment_ocid
  name_prefix      = var.name_prefix
  lb_subnet_id     = module.network.lb_subnet_id
  certificate_name = module.certificates.certificate_name
  freeform_tags    = var.freeform_tags
}

module "certificates" {
  source = "../../modules/certificates"

  load_balancer_id       = module.loadbalancer.load_balancer_id
  public_certificate_pem = var.public_certificate_pem
  ca_certificate_pem     = var.ca_certificate_pem
  private_key_pem        = var.private_key_pem
}

module "compute" {
  source = "../../modules/compute"

  compartment_ocid     = var.compartment_ocid
  name_prefix          = var.name_prefix
  image_ocid           = var.image_ocid
  availability_domains = var.availability_domains
  app_subnet_id        = module.network.app_subnet_id
  load_balancer_id     = module.loadbalancer.load_balancer_id
  backend_set_name     = module.loadbalancer.backend_set_name
  freeform_tags        = var.freeform_tags
}

module "iam" {
  source = "../../modules/iam"

  compartment_ocid = var.compartment_ocid
  tenancy_ocid     = var.tenancy_ocid
  name_prefix      = var.name_prefix
  instance_pool_id = module.compute.instance_pool_id
  freeform_tags    = var.freeform_tags
}

module "monitoring" {
  source = "../../modules/monitoring"

  compartment_ocid = var.compartment_ocid
  name_prefix      = var.name_prefix
  alarm_email      = var.alarm_email
  freeform_tags    = var.freeform_tags
}
