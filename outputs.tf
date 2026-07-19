output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the path attachment —
    {logical_interface_profile_dn}/rspathL3OutAtt-[{target_dn}]. This is the
    primary cross-module reference: pass it downstream wherever the physical
    attachment point of this L3Out interface needs to be identified.
  EOT
  value       = aci_l3out_path_attachment.this.id
}

output "target_dn" {
  description = "DN of the physical/PC/vPC-bundle interface path this L3Out attaches to (l3extPathAttach.tDn)."
  value       = aci_l3out_path_attachment.this.target_dn
}

output "secondary_ip_dns" {
  description = "Map of secondary_ips key => secondary IP DN (l3extIp) for every managed secondary IP."
  value       = { for k, r in aci_l3out_path_attachment_secondary_ip.this : k => r.id }
}

output "vpc_member_dns" {
  description = "Map of vpc_members key => vPC member DN (l3outVpcMember) for every managed side."
  value       = { for k, r in aci_l3out_vpc_member.this : k => r.id }
}

output "floating_svi_dns" {
  description = "Map of floating_svis key => floating SVI DN (l3extVirtualLIfP) for every managed floating SVI."
  value       = { for k, r in aci_l3out_floating_svi.this : k => r.id }
}

output "loopback_interface_profile_dns" {
  description = "Map of loopback_interface_profiles key => loopback interface profile DN (l3extLoopBackIfP)."
  value       = { for k, r in aci_l3out_loopback_interface_profile.this : k => r.id }
}

output "node_sid_profile_dns" {
  description = "Map of node_sid_profiles key => SR-MPLS node SID profile DN (mplsNodeSidP)."
  value       = { for k, r in aci_l3out_node_sid_profile.this : k => r.id }
}
