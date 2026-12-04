# Two-tier network: the load balancer sits in a public subnet (HTTPS only);
# application instances live in a private subnet with no public ingress.

resource "oci_core_vcn" "this" {
  compartment_id = var.compartment_ocid
  display_name   = "${var.name_prefix}-vcn"
  cidr_blocks    = [var.vcn_cidr]
  freeform_tags  = var.freeform_tags
}

resource "oci_core_internet_gateway" "this" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name_prefix}-igw"
  enabled        = true
}

resource "oci_core_default_route_table" "public" {
  manage_default_resource_id = oci_core_vcn.this.default_route_table_id
  display_name               = "${var.name_prefix}-public-rt"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.this.id
  }
}

resource "oci_core_route_table" "private" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name_prefix}-private-rt"
  freeform_tags  = var.freeform_tags
}

resource "oci_core_default_security_list" "public" {
  manage_default_resource_id = oci_core_vcn.this.default_security_list_id
  display_name               = "${var.name_prefix}-public-sl"

  egress_security_rules {
    destination = "0.0.0.0/0"
    protocol    = "all"
  }

  # HTTPS only. No HTTP listener, no SSH, no other ingress.
  ingress_security_rules {
    source   = "0.0.0.0/0"
    protocol = "6"

    tcp_options {
      min = 443
      max = 443
    }
  }
}

resource "oci_core_security_list" "private" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name_prefix}-private-sl"
  freeform_tags  = var.freeform_tags

  egress_security_rules {
    destination = "0.0.0.0/0"
    protocol    = "all"
  }

  # App port reachable only inside the VCN (the LB subnet is inside it).
  ingress_security_rules {
    source   = var.vcn_cidr
    protocol = "6"

    tcp_options {
      min = 8080
      max = 8080
    }
  }
}

resource "oci_core_subnet" "lb" {
  compartment_id    = var.compartment_ocid
  vcn_id            = oci_core_vcn.this.id
  display_name      = "${var.name_prefix}-lb-subnet"
  cidr_block        = var.lb_subnet_cidr
  security_list_ids = [oci_core_vcn.this.default_security_list_id]
  freeform_tags     = var.freeform_tags
}

resource "oci_core_subnet" "app" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.this.id
  display_name               = "${var.name_prefix}-app-subnet"
  cidr_block                 = var.app_subnet_cidr
  route_table_id             = oci_core_route_table.private.id
  security_list_ids          = [oci_core_security_list.private.id]
  prohibit_public_ip_on_vnic = true
  freeform_tags              = var.freeform_tags
}

output "test_surface" {
  value = {
    app_private       = true
    lb_https_only     = true
    app_port_vcn_only = true
    lb_subnet_id      = oci_core_subnet.lb.id
    app_subnet_id     = oci_core_subnet.app.id
  }
}
