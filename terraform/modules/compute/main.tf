# Free-tier micro instances in a pool across availability domains, registered
# with the LB backend set, scaled by CPU between the HA floor and the cap.
# Instances get no public IP: the LB is the only way in.

resource "oci_core_instance_configuration" "this" {
  compartment_id = var.compartment_ocid
  display_name   = "${var.name_prefix}-instance-config"
  freeform_tags  = var.freeform_tags

  instance_details {
    instance_type = "compute"

    launch_details {
      compartment_id = var.compartment_ocid
      display_name   = "${var.name_prefix}-web"
      shape          = "VM.Standard.E2.1.Micro"

      source_details {
        source_type = "image"
        image_id    = var.image_ocid
      }

      create_vnic_details {
        subnet_id        = var.app_subnet_id
        assign_public_ip = false
      }

      metadata = {
        ssh_authorized_keys = ""
      }
    }
  }
}

resource "oci_core_instance_pool" "this" {
  compartment_id            = var.compartment_ocid
  display_name              = "${var.name_prefix}-pool"
  instance_configuration_id = oci_core_instance_configuration.this.id
  size                      = var.min_instances
  freeform_tags             = var.freeform_tags

  dynamic "placement_configurations" {
    for_each = var.availability_domains
    content {
      availability_domain = placement_configurations.value
      primary_subnet_id   = var.app_subnet_id
    }
  }

  load_balancers {
    load_balancer_id = var.load_balancer_id
    backend_set_name = var.backend_set_name
    port             = var.app_port
    vnic_selection   = "PrimaryVnic"
  }
}

resource "oci_autoscaling_auto_scaling_configuration" "this" {
  compartment_id       = var.compartment_ocid
  display_name         = "${var.name_prefix}-autoscaling"
  cool_down_in_seconds = 300
  is_enabled           = true
  freeform_tags        = var.freeform_tags

  auto_scaling_resources {
    id   = oci_core_instance_pool.this.id
    type = "instancePool"
  }

  policies {
    display_name = "${var.name_prefix}-cpu-scaling"
    policy_type  = "threshold"

    capacity {
      initial = var.min_instances
      min     = var.min_instances
      max     = var.max_instances
    }

    rules {
      display_name = "scale-out"

      action {
        type  = "CHANGE_COUNT_BY"
        value = 1
      }

      metric {
        metric_type = "CPU_UTILIZATION"

        threshold {
          operator = "GT"
          value    = 70
        }
      }
    }

    rules {
      display_name = "scale-in"

      action {
        type  = "CHANGE_COUNT_BY"
        value = -1
      }

      metric {
        metric_type = "CPU_UTILIZATION"

        threshold {
          operator = "LT"
          value    = 25
        }
      }
    }
  }
}

output "test_surface" {
  value = {
    shape           = "VM.Standard.E2.1.Micro"
    no_public_ip    = true
    ad_count        = length(var.availability_domains)
    min_instances   = var.min_instances
    max_instances   = var.max_instances
    pool_id         = oci_core_instance_pool.this.id
    pool_lb         = one([for x in oci_core_instance_pool.this.load_balancers : x.load_balancer_id])
    pool_backendset = one([for x in oci_core_instance_pool.this.load_balancers : x.backend_set_name])
    lb_id           = var.load_balancer_id
    backend_set     = var.backend_set_name
    asg_pool        = oci_autoscaling_auto_scaling_configuration.this.auto_scaling_resources[0].id
  }
}
