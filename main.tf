# ── Keystone: the path attachment ────────────────────────────────────────────────
# The path attachment (l3extPathAttach) binds the parent Logical Interface
# Profile to a physical port, port-channel, or vPC-bundle interface path — the
# point where an L3Out's routed connectivity leaves the fabric. Its id is
# {logical_interface_profile_dn}/rspathL3OutAtt-[{target_dn}]. `target_dn` and
# `if_inst_t` are immutable — a change forces a new path attachment. This is a
# classic (SDKv2) resource: the parent is wired through the resource's only
# parent-scoping argument, logical_interface_profile_dn (there is no deprecated
# tenant_dn/parent_dn alternative on this resource).
resource "aci_l3out_path_attachment" "this" {
  logical_interface_profile_dn = var.logical_interface_profile_dn
  target_dn                    = var.l3out_path_attachment.target_dn
  if_inst_t                    = var.l3out_path_attachment.if_inst_t

  addr        = var.l3out_path_attachment.addr
  encap       = var.l3out_path_attachment.encap
  encap_scope = var.l3out_path_attachment.encap_scope
  mode        = var.l3out_path_attachment.mode
  mac         = var.l3out_path_attachment.mac
  mtu         = var.l3out_path_attachment.mtu
  ll_addr     = var.l3out_path_attachment.ll_addr
  target_dscp = var.l3out_path_attachment.target_dscp

  # Boolean-style knobs are surfaced as bool for ergonomics and rendered to the
  # provider's "enabled"/"disabled" strings (not "yes"/"no" — verified against
  # the live provider schema for this resource).
  autostate = var.l3out_path_attachment.autostate ? "enabled" : "disabled"
  ipv6_dad  = var.l3out_path_attachment.ipv6_dad ? "enabled" : "disabled"

  annotation  = var.l3out_path_attachment.annotation
  description = var.l3out_path_attachment.description
}

# ── Children: secondary IPs ──────────────────────────────────────────────────────
# One aci_l3out_path_attachment_secondary_ip (l3extIp) per entry, iterated with
# for_each over a keyed map so inserts/removals never churn the whole set.
# Created under the path attachment via l3out_path_attachment_dn.
resource "aci_l3out_path_attachment_secondary_ip" "this" {
  for_each = var.secondary_ips

  l3out_path_attachment_dn = aci_l3out_path_attachment.this.id
  addr                     = each.value.addr

  dhcp_relay = each.value.dhcp_relay ? "enabled" : "disabled"
  ipv6_dad   = each.value.ipv6_dad ? "enabled" : "disabled"

  description = each.value.description
  name_alias  = each.value.name_alias
  annotation  = each.value.annotation
}

# ── Children: vPC member (per-leg) addressing ────────────────────────────────────
# One aci_l3out_vpc_member (l3outVpcMember) per side (A/B), iterated with
# for_each. Only meaningful when target_dn addresses a vPC-bundle interface path.
# Created under the path attachment via leaf_port_dn.
resource "aci_l3out_vpc_member" "this" {
  for_each = var.vpc_members

  leaf_port_dn = aci_l3out_path_attachment.this.id
  side         = each.value.side

  addr     = each.value.addr
  ll_addr  = each.value.ll_addr
  ipv6_dad = each.value.ipv6_dad ? "enabled" : "disabled"

  description = each.value.description
  name_alias  = each.value.name_alias
  annotation  = each.value.annotation
}

# ── Siblings: floating SVIs ───────────────────────────────────────────────────────
# One aci_l3out_floating_svi (l3extVirtualLIfP) per entry, iterated with
# for_each. A floating SVI is a sibling attachment mechanism on the same
# Logical Interface Profile as the keystone path attachment (not a descendant
# of it), so it is wired from var.logical_interface_profile_dn directly.
resource "aci_l3out_floating_svi" "this" {
  for_each = var.floating_svis

  logical_interface_profile_dn = var.logical_interface_profile_dn
  node_dn                      = each.value.node_dn
  encap                        = each.value.encap
  if_inst_t                    = each.value.if_inst_t
  encap_scope                  = each.value.encap_scope
  mode                         = each.value.mode

  autostate = each.value.autostate ? "enabled" : "disabled"
  ipv6_dad  = each.value.ipv6_dad ? "enabled" : "disabled"

  addr        = each.value.addr
  mac         = each.value.mac
  ll_addr     = each.value.ll_addr
  mtu         = each.value.mtu
  target_dscp = each.value.target_dscp
  annotation  = each.value.annotation
  description = each.value.description

  # Typed dynamic-path relation (l3extRsDynPathAtt) — the physical/VMM domain(s)
  # the floating address is reachable through. A classic (SDKv2) repeatable
  # block (TypeSet), not a typed relation_to_* attribute — confirmed against the
  # live provider schema.
  dynamic "relation_l3ext_rs_dyn_path_att" {
    for_each = each.value.relation_l3ext_rs_dyn_path_att

    content {
      tdn                    = relation_l3ext_rs_dyn_path_att.value.tdn
      floating_address       = relation_l3ext_rs_dyn_path_att.value.floating_address
      enhanced_lag_policy_dn = relation_l3ext_rs_dyn_path_att.value.enhanced_lag_policy_dn
      encap                  = relation_l3ext_rs_dyn_path_att.value.encap

      # This nested block's enable flags use "Enabled"/"Disabled" — distinct
      # capitalization from the resource-level "enabled"/"disabled" strings
      # above; both were confirmed against the live provider schema.
      forged_transmit  = relation_l3ext_rs_dyn_path_att.value.forged_transmit ? "Enabled" : "Disabled"
      mac_change       = relation_l3ext_rs_dyn_path_att.value.mac_change ? "Enabled" : "Disabled"
      promiscuous_mode = relation_l3ext_rs_dyn_path_att.value.promiscuous_mode ? "Enabled" : "Disabled"
    }
  }
}

# ── Siblings: loopback interface profiles (SR-MPLS) ──────────────────────────────
# One aci_l3out_loopback_interface_profile (l3extLoopBackIfP) per entry,
# iterated with for_each. Each entry attaches to its own fabric-node binding
# under the L3Out's node profile — a sibling branch of the MIT — so each entry
# carries its own required parent DN rather than being wired from the keystone.
resource "aci_l3out_loopback_interface_profile" "this" {
  for_each = var.loopback_interface_profiles

  fabric_node_dn = each.value.fabric_node_dn
  addr           = each.value.addr

  description = each.value.description
  name_alias  = each.value.name_alias
  annotation  = each.value.annotation
}

# ── Grandchildren: SR-MPLS node SID profiles ─────────────────────────────────────
# One aci_l3out_node_sid_profile (mplsNodeSidP) per entry, nested under this
# module's own loopback_interface_profiles via each entry's loopback_key. This
# is a migrated (plugin-framework) resource: annotations/tags are typed
# {key, value} lists, converted from the ergonomic {key = value} map inputs.
resource "aci_l3out_node_sid_profile" "this" {
  for_each = var.node_sid_profiles

  parent_dn        = aci_l3out_loopback_interface_profile.this[each.value.loopback_key].id
  segment_id       = each.value.segment_id
  loopback_address = each.value.loopback_address
  name             = each.value.name

  description = each.value.description
  name_alias  = each.value.name_alias
  annotation  = each.value.annotation

  annotations = length(each.value.annotations) > 0 ? [
    for k, v in each.value.annotations : { key = k, value = v }
  ] : null
  tags = length(each.value.tags) > 0 ? [
    for k, v in each.value.tags : { key = k, value = v }
  ] : null

  lifecycle {
    precondition {
      condition     = contains(keys(var.loopback_interface_profiles), each.value.loopback_key)
      error_message = "node_sid_profiles[\"${each.key}\"].loopback_key (\"${each.value.loopback_key}\") does not match any key in loopback_interface_profiles."
    }
  }
}
