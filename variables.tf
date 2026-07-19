variable "logical_interface_profile_dn" {
  type        = string
  description = <<-EOT
    Distinguished Name (DN) of the parent Logical Interface Profile this path
    attachment (and any floating SVIs) are created under (e.g.
    module.l3_outside.logical_interface_profile_dns["leaf101-102"], DN format
    uni/tn-{tenant}/out-{l3out}/lnodep-{node-profile}/lifp-{interface-profile}).
    Wired to the path attachment's logical_interface_profile_dn. Required — a
    path attachment cannot exist outside a Logical Interface Profile.
  EOT

  validation {
    condition     = can(regex("^uni/tn-[^/]+/out-[^/]+/lnodep-[^/]+/lifp-[^/]+$", var.logical_interface_profile_dn))
    error_message = "logical_interface_profile_dn must be a logical interface profile DN of the form uni/tn-{tenant}/out-{l3out}/lnodep-{node-profile}/lifp-{interface-profile}."
  }
}

variable "l3out_path_attachment" {
  description = <<-EOT
    The L3Out path attachment to manage (resource aci_l3out_path_attachment,
    class l3extPathAttach, DN {logical_interface_profile_dn}/rspathL3OutAtt-[{target_dn}]).

    A path attachment binds an L3Out's Logical Interface Profile to a physical
    port, port-channel, or vPC-bundle interface path — the point where routed
    connectivity actually leaves the fabric. The minimal call (`target_dn` +
    `if_inst_t`) produces the provider's documented defaults: autostate
    disabled (the conservative posture — the port does not auto-flap with the
    protocol state), IPv6 Duplicate Address Detection enabled, and an
    unconstrained (`unspecified`) target DSCP.

    object({
      target_dn   = string                                    # REQUIRED. DN of the physical/PC/vPC-bundle interface path this L3Out attaches to (e.g. topology/pod-1/paths-101/pathep-[eth1/1], or a protpaths-* DN for a vPC bundle). Immutable — a change forces replacement.
      if_inst_t   = string                                     # REQUIRED. Interface type: ext-svi | l3-port | sub-interface | unspecified. Immutable — a change forces replacement.
      addr        = optional(string, null)                     # Primary IP address/CIDR of the path (required in practice for ext-svi/sub-interface). null lets the provider default (0.0.0.0, i.e. unset).
      encap       = optional(string, "unknown")                # Encapsulation (e.g. "vlan-100") for ext-svi/sub-interface. "unknown" (untagged) by default.
      encap_scope = optional(string, "local")                  # ctx | local. Leaf-local scope by default (narrower than fabric/VRF-wide "ctx").
      mode        = optional(string, "regular")                # native | regular | untagged. Switchport trunk mode.
      mac         = optional(string, null)                     # Override MAC address. null leaves the provider's auto-generated address.
      mtu         = optional(string, "inherit")                 # "inherit" or a decimal string 576-9216. Inherits from the underlying port by default.
      autostate   = optional(bool, false)                      # Auto-disable the SVI when the routing protocol is down. Off by default (provider default).
      ipv6_dad    = optional(bool, true)                       # IPv6 Duplicate Address Detection. Enabled by default (provider default, safer).
      ll_addr     = optional(string, null)                     # Override IPv6 link-local address. null leaves the provider's auto-generated address.
      target_dscp = optional(string, "unspecified")            # DSCP marking applied to the path. "unspecified" (no marking) by default.
      annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      description = optional(string, null)                     # Free-form description.
    })
  EOT

  type = object({
    target_dn   = string
    if_inst_t   = string
    addr        = optional(string, null)
    encap       = optional(string, "unknown")
    encap_scope = optional(string, "local")
    mode        = optional(string, "regular")
    mac         = optional(string, null)
    mtu         = optional(string, "inherit")
    autostate   = optional(bool, false)
    ipv6_dad    = optional(bool, true)
    ll_addr     = optional(string, null)
    target_dscp = optional(string, "unspecified")
    annotation  = optional(string, "orchestrator:terraform")
    description = optional(string, null)
  })

  validation {
    condition     = contains(["ext-svi", "l3-port", "sub-interface", "unspecified"], var.l3out_path_attachment.if_inst_t)
    error_message = "l3out_path_attachment.if_inst_t must be one of: ext-svi, l3-port, sub-interface, unspecified."
  }
  validation {
    condition     = contains(["ctx", "local"], var.l3out_path_attachment.encap_scope)
    error_message = "l3out_path_attachment.encap_scope must be one of: ctx, local."
  }
  validation {
    condition     = contains(["native", "regular", "untagged"], var.l3out_path_attachment.mode)
    error_message = "l3out_path_attachment.mode must be one of: native, regular, untagged."
  }
  validation {
    condition = contains([
      "AF11", "AF12", "AF13", "AF21", "AF22", "AF23", "AF31", "AF32", "AF33", "AF41", "AF42", "AF43",
      "CS0", "CS1", "CS2", "CS3", "CS4", "CS5", "CS6", "CS7", "EF", "VA", "unspecified"
    ], var.l3out_path_attachment.target_dscp)
    error_message = "l3out_path_attachment.target_dscp must be one of the standard DSCP class names (AF11-AF43, CS0-CS7, EF, VA) or unspecified."
  }
  validation {
    condition     = var.l3out_path_attachment.mtu == "inherit" || (can(tonumber(var.l3out_path_attachment.mtu)) && tonumber(var.l3out_path_attachment.mtu) >= 576 && tonumber(var.l3out_path_attachment.mtu) <= 9216)
    error_message = "l3out_path_attachment.mtu must be \"inherit\" or a decimal string from 576 to 9216."
  }
}

variable "secondary_ips" {
  description = <<-EOT
    Secondary IP addresses on this path attachment (resource
    aci_l3out_path_attachment_secondary_ip, class l3extIp), as a map keyed by a
    stable natural key — typically the address itself. Empty (the default)
    creates no secondary IPs.

    map(object({
      addr        = string                                     # REQUIRED. Secondary IP address/CIDR, e.g. "10.0.1.2/24".
      dhcp_relay  = optional(bool, false)                       # Treat as a DHCP relay gateway address. Off by default.
      ipv6_dad    = optional(bool, true)                        # IPv6 Duplicate Address Detection. Enabled by default.
      description = optional(string, null)
      name_alias  = optional(string, null)
      annotation  = optional(string, "orchestrator:terraform")
    }))
  EOT

  type = map(object({
    addr        = string
    dhcp_relay  = optional(bool, false)
    ipv6_dad    = optional(bool, true)
    description = optional(string, null)
    name_alias  = optional(string, null)
    annotation  = optional(string, "orchestrator:terraform")
  }))
  default = {}
}

variable "vpc_members" {
  description = <<-EOT
    vPC member (per-leg) addressing under this path attachment (resource
    aci_l3out_vpc_member, class l3outVpcMember), as a map keyed by side —
    "A" or "B". Only meaningful when l3out_path_attachment.target_dn addresses
    a vPC-bundle interface path (a protpaths-* DN). Empty (the default)
    creates no vPC member addressing.

    map(object({
      side        = string                                     # REQUIRED. A | B. Should match the map key.
      addr        = optional(string, null)                      # Per-leg IP address/CIDR. null leaves the provider default.
      ll_addr     = optional(string, null)                      # Override IPv6 link-local address. null leaves the provider's auto-generated address.
      ipv6_dad    = optional(bool, true)                        # IPv6 Duplicate Address Detection. Enabled by default.
      description = optional(string, null)
      name_alias  = optional(string, null)
      annotation  = optional(string, "orchestrator:terraform")
    }))
  EOT

  type = map(object({
    side        = string
    addr        = optional(string, null)
    ll_addr     = optional(string, null)
    ipv6_dad    = optional(bool, true)
    description = optional(string, null)
    name_alias  = optional(string, null)
    annotation  = optional(string, "orchestrator:terraform")
  }))
  default = {}

  validation {
    condition     = alltrue([for k, m in var.vpc_members : contains(["A", "B"], m.side)])
    error_message = "Every vpc_members[*].side must be one of: A, B."
  }
}

variable "floating_svis" {
  description = <<-EOT
    Floating SVIs on the same Logical Interface Profile (resource
    aci_l3out_floating_svi, class l3extVirtualLIfP), as a map keyed by a
    stable natural key. A floating SVI is a sibling attachment mechanism under
    the same logical_interface_profile_dn as this module's path attachment —
    it lets an L3Out's routed interface float across the fabric nodes backing
    a domain (physical or VMM) rather than pinning to one static path. Empty
    (the default) creates no floating SVIs.

    map(object({
      node_dn     = string                                     # REQUIRED. DN of the fabric node this floating SVI is defined on.
      encap       = string                                      # REQUIRED. Encapsulation, e.g. "vlan-100".
      if_inst_t   = optional(string, "unspecified")             # ext-svi | l3-port | sub-interface | unspecified.
      encap_scope = optional(string, "local")                   # ctx | local. Leaf-local scope by default.
      mode        = optional(string, "regular")                 # native | regular | untagged.
      autostate   = optional(bool, false)                       # Off by default (provider default).
      ipv6_dad    = optional(bool, true)                        # Enabled by default.
      addr        = optional(string, null)                      # Primary IP address/CIDR. null leaves the provider default.
      mac         = optional(string, null)                      # Override MAC address. null leaves the provider's auto-generated address.
      ll_addr     = optional(string, null)                      # Override IPv6 link-local address.
      mtu         = optional(string, "inherit")                 # "inherit" or a decimal string 576-9216.
      target_dscp = optional(string, "unspecified")             # DSCP marking. "unspecified" by default.
      annotation  = optional(string, "orchestrator:terraform")
      description = optional(string, null)

      # Typed dynamic-path relations (class l3extRsDynPathAtt) — the domain(s)
      # (physical or VMM) the floating address is reachable through. Empty
      # (the default) manages no dynamic-path relations.
      relation_l3ext_rs_dyn_path_att = optional(list(object({
        tdn                    = string                          # REQUIRED. DN of the target physical/VMM domain.
        floating_address       = string                          # REQUIRED. The floating IP address/CIDR.
        forged_transmit        = optional(bool, false)            # VMM domain forged-transmit posture. Off (secure) by default.
        mac_change             = optional(bool, false)            # VMM domain MAC-change posture. Off (secure) by default.
        promiscuous_mode       = optional(bool, false)            # VMM domain promiscuous-mode posture. Off (secure) by default.
        enhanced_lag_policy_dn = optional(string, null)            # DN of an enhanced LAG policy, if any.
        encap                  = optional(string, null)            # Access port VLAN (vlan-###), physical domain only. null leaves it unset.
      })), [])
    }))
  EOT

  type = map(object({
    node_dn     = string
    encap       = string
    if_inst_t   = optional(string, "unspecified")
    encap_scope = optional(string, "local")
    mode        = optional(string, "regular")
    autostate   = optional(bool, false)
    ipv6_dad    = optional(bool, true)
    addr        = optional(string, null)
    mac         = optional(string, null)
    ll_addr     = optional(string, null)
    mtu         = optional(string, "inherit")
    target_dscp = optional(string, "unspecified")
    annotation  = optional(string, "orchestrator:terraform")
    description = optional(string, null)

    relation_l3ext_rs_dyn_path_att = optional(list(object({
      tdn                    = string
      floating_address       = string
      forged_transmit        = optional(bool, false)
      mac_change             = optional(bool, false)
      promiscuous_mode       = optional(bool, false)
      enhanced_lag_policy_dn = optional(string, null)
      encap                  = optional(string, null)
    })), [])
  }))
  default = {}

  validation {
    condition     = alltrue([for k, s in var.floating_svis : contains(["ext-svi", "l3-port", "sub-interface", "unspecified"], s.if_inst_t)])
    error_message = "Every floating_svis[*].if_inst_t must be one of: ext-svi, l3-port, sub-interface, unspecified."
  }
  validation {
    condition     = alltrue([for k, s in var.floating_svis : contains(["ctx", "local"], s.encap_scope)])
    error_message = "Every floating_svis[*].encap_scope must be one of: ctx, local."
  }
  validation {
    condition     = alltrue([for k, s in var.floating_svis : contains(["native", "regular", "untagged"], s.mode)])
    error_message = "Every floating_svis[*].mode must be one of: native, regular, untagged."
  }
  validation {
    condition = alltrue([
      for k, s in var.floating_svis : contains([
        "AF11", "AF12", "AF13", "AF21", "AF22", "AF23", "AF31", "AF32", "AF33", "AF41", "AF42", "AF43",
        "CS0", "CS1", "CS2", "CS3", "CS4", "CS5", "CS6", "CS7", "EF", "VA", "unspecified"
      ], s.target_dscp)
    ])
    error_message = "Every floating_svis[*].target_dscp must be one of the standard DSCP class names (AF11-AF43, CS0-CS7, EF, VA) or unspecified."
  }
}

variable "loopback_interface_profiles" {
  description = <<-EOT
    L3Out loopback interface profiles for SR-MPLS (resource
    aci_l3out_loopback_interface_profile, class l3extLoopBackIfP), as a map
    keyed by a stable natural key (typically the fabric node identifier). Each
    entry attaches to its own fabric-node binding under the L3Out's node
    profile — a sibling branch of the MIT, not a descendant of the path
    attachment or the Logical Interface Profile — so each entry carries its own
    required parent DN. Empty (the default) creates no loopback interface
    profiles.

    map(object({
      fabric_node_dn = string                                   # REQUIRED. DN of the parent fabric-node binding (class l3extRsNodeL3OutAtt) under the L3Out's node profile, e.g. uni/tn-{tenant}/out-{l3out}/lnodep-{node-profile}/rsnodeL3OutAtt-[topology/pod-1/node-101].
      addr           = string                                   # REQUIRED. Loopback IP address, e.g. "10.0.0.101".
      description    = optional(string, null)
      name_alias     = optional(string, null)
      annotation     = optional(string, "orchestrator:terraform")
    }))
  EOT

  type = map(object({
    fabric_node_dn = string
    addr           = string
    description    = optional(string, null)
    name_alias     = optional(string, null)
    annotation     = optional(string, "orchestrator:terraform")
  }))
  default = {}
}

variable "node_sid_profiles" {
  description = <<-EOT
    SR-MPLS Segment ID profiles nested under this module's loopback interface
    profiles (resource aci_l3out_node_sid_profile, class mplsNodeSidP), as a
    map keyed by a stable natural key. Each entry's `loopback_key` selects the
    loopback_interface_profiles entry it nests under. Empty (the default)
    creates no node SID profiles.

    map(object({
      loopback_key     = string                                 # REQUIRED. Key into loopback_interface_profiles this SID profile is created under.
      segment_id       = string                                 # REQUIRED. The SR-MPLS segment ID, as a decimal string.
      loopback_address = optional(string, null)                 # Loopback address the segment ID is associated with. null leaves the provider default.
      name             = optional(string, null)                 # Name of the SID profile. null lets the provider assign/compute it.
      description      = optional(string, null)
      name_alias       = optional(string, null)
      annotation       = optional(string, "orchestrator:terraform")
      annotations      = optional(map(string), {})               # tagAnnotation {key,value} pairs as a {key = value} map.
      tags             = optional(map(string), {})               # tagTag {key,value} pairs as a {key = value} map.
    }))
  EOT

  type = map(object({
    loopback_key     = string
    segment_id       = string
    loopback_address = optional(string, null)
    name             = optional(string, null)
    description      = optional(string, null)
    name_alias       = optional(string, null)
    annotation       = optional(string, "orchestrator:terraform")
    annotations      = optional(map(string), {})
    tags             = optional(map(string), {})
  }))
  default = {}
}
