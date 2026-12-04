# Minimal identity for the web instances: a dynamic group scoped to the
# instance pool, and a single statement letting those instances emit metrics
# (used by the autoscaling policy and the alarms).

resource "oci_identity_dynamic_group" "pool" {
  compartment_id = var.tenancy_ocid
  name           = "${var.name_prefix}-pool-dg"
  description    = "Instances of the ${var.name_prefix} instance pool"
  matching_rule  = "resource.id = '${var.instance_pool_id}'"
  freeform_tags  = var.freeform_tags
}

resource "oci_identity_policy" "pool" {
  compartment_id = var.compartment_ocid
  name           = "${var.name_prefix}-pool-policy"
  description    = "Metrics access for ${var.name_prefix} web instances"

  statements = [
    "Allow dynamic-group ${oci_identity_dynamic_group.pool.name} to use metrics in compartment id ${var.compartment_ocid}",
  ]

  freeform_tags = var.freeform_tags
}

output "test_surface" {
  value = {
    statement_count = 1
    dg_id           = oci_identity_dynamic_group.pool.id
    dg_rule         = oci_identity_dynamic_group.pool.matching_rule
  }
}
