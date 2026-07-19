# SCOPE.md — terraform-aci-l3out-path-attachment

## Design intent

Manage the objects that together bind a Cisco ACI **L3Out**'s Logical Interface Profile to the physical
fabric as one coherent unit: the **path attachment** (`aci_l3out_path_attachment`, class `l3extPathAttach`,
DN `{logical_interface_profile_dn}/rspathL3OutAtt-[{target_dn}]`) is the keystone — the point where a
Logical Interface Profile binds to a physical port, port-channel, or vPC-bundle interface path. Its
secondary IPs and vPC per-leg addressing are meaningless on their own and belong to it, so they live here.
Floating SVIs are a sibling attachment mechanism on the same Logical Interface Profile (used for
domain-floating routed interfaces instead of a static path), and loopback interface profiles / SR-MPLS node
SID profiles are the per-node attachment surface used for segment-routing L3Outs — both attach to the same
region of the ACI object model as the path attachment and are authored, versioned, and reviewed alongside
it. The parent Logical Interface Profile, the L3Out's node profile and its fabric-node bindings, and any
physical/VMM domain referenced by a floating SVI's dynamic-path relation are owned by their own modules and
consumed by reference.

## In scope

- `aci_l3out_path_attachment.this` — the path attachment (single keystone), including its interface
  posture (`if_inst_t`, `encap`, `encap_scope`, `mode`, `mtu`, `autostate`, `ipv6_dad`, `target_dscp`) and
  the metadata tail (`annotation`, `description`).
- `aci_l3out_path_attachment_secondary_ip.this` — secondary IPs under the path attachment, created with
  `for_each` over a typed `secondary_ips` map keyed by a stable natural key (typically the address).
- `aci_l3out_vpc_member.this` — per-leg (side A/B) vPC addressing under the path attachment, created with
  `for_each` over a typed `vpc_members` map keyed by side.
- `aci_l3out_floating_svi.this` — floating SVIs on the same Logical Interface Profile, created with
  `for_each` over a typed `floating_svis` map, including the typed `relation_l3ext_rs_dyn_path_att`
  dynamic-path block(s).
- `aci_l3out_loopback_interface_profile.this` — SR-MPLS loopback interface profiles, created with
  `for_each` over a typed `loopback_interface_profiles` map, each carrying its own required
  `fabric_node_dn`.
- `aci_l3out_node_sid_profile.this` — SR-MPLS Segment ID profiles nested under this module's own loopback
  interface profiles, created with `for_each` over a typed `node_sid_profiles` map keyed by a stable
  natural key, each entry selecting its parent loopback profile via `loopback_key`.

## Out of scope / consumed by DN

- The parent Logical Interface Profile (`logical_interface_profile_dn`) — owned by `terraform-aci-l3-outside`
  (its logical interface profile children), consumed as the path attachment's and floating SVIs'
  `logical_interface_profile_dn`.
- The fabric-node binding each `loopback_interface_profiles` entry attaches to
  (`loopback_interface_profiles[*].fabric_node_dn`) — owned by `terraform-aci-l3-outside` (its logical
  node-to-fabric-node bindings), consumed by DN. This is a **sibling** reference, not a descendant of this
  module's keystone: the fabric-node binding attaches to the L3Out's node-profile tree, not to the path
  attachment's own DN.
- Any physical or VMM domain referenced by `floating_svis[*].relation_l3ext_rs_dyn_path_att[*].tdn` — owned
  by its own module (e.g. a physical-domain or VMM-domain module) and consumed by DN.
- Any enhanced LAG policy referenced by `relation_l3ext_rs_dyn_path_att[*].enhanced_lag_policy_dn` — owned
  by its own module and consumed by DN.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `logical_interface_profile_dn` | string (DN) | terraform-aci-l3-outside |
| `l3out_path_attachment` | object({...}) | caller (target interface path + interface posture + metadata) |
| `secondary_ips` | map(object({...})) | caller |
| `vpc_members` | map(object({...})) | caller |
| `floating_svis` | map(object({...})) | caller |
| `floating_svis[*].relation_l3ext_rs_dyn_path_att[*].tdn` | string (DN), optional | physical-domain / VMM-domain module |
| `loopback_interface_profiles` | map(object({...})) | caller |
| `loopback_interface_profiles[*].fabric_node_dn` | string (DN) | terraform-aci-l3-outside (logical node-to-fabric-node bindings) |
| `node_sid_profiles` | map(object({...})) | caller |

## 🔑 Required APIC Roles & Privileges

- Role `tenant-admin` (or a custom role with **l3-ext** / **tenant-networking** write privilege) scoped to
  the tenant's security domain, to create/modify the path attachment, its secondary IPs and vPC member
  addressing, floating SVIs, loopback interface profiles, and node SID profiles.
- **Read** on the parent Logical Interface Profile, the referenced fabric-node bindings, and any physical
  or VMM domain / enhanced LAG policy referenced by a floating SVI's dynamic-path relation.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) with the provider configured and authenticated by the caller (never in this
  module); in production, `insecure = false` with proper CA trust.
- The parent Logical Interface Profile exists so the provider's DN validation passes for the path
  attachment and any floating SVIs.
- The physical port, port-channel, or vPC-bundle interface path targeted by `l3out_path_attachment.target_dn`
  exists in the fabric's access policies.
- Each fabric-node binding targeted by `loopback_interface_profiles[*].fabric_node_dn` exists (SR-MPLS
  loopback profiles attach to it, not to the Logical Interface Profile).
- Any physical/VMM domain and enhanced LAG policy referenced by a floating SVI's dynamic-path relation
  exist.
- SR-MPLS must be enabled on the fabric and the L3Out for `loopback_interface_profiles` /
  `node_sid_profiles` to take operational effect.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Path attachment DN (`{logical_interface_profile_dn}/rspathL3OutAtt-[{target_dn}]`) | audits / downstream reference |
| `target_dn` | The interface path DN the attachment targets | audits |
| `secondary_ip_dns` | Map of `secondary_ips` key → secondary IP DN | audits / downstream reference |
| `vpc_member_dns` | Map of `vpc_members` key → vPC member DN | audits |
| `floating_svi_dns` | Map of `floating_svis` key → floating SVI DN | audits / downstream reference |
| `loopback_interface_profile_dns` | Map of `loopback_interface_profiles` key → loopback interface profile DN | node-SID wiring, audits |
| `node_sid_profile_dns` | Map of `node_sid_profiles` key → node SID profile DN | audits |

## Provider gotchas

- `l3out_path_attachment.target_dn` and `.if_inst_t` are immutable (force-new) — changing either replaces
  the path attachment and everything created under it (secondary IPs, vPC member addressing).
- `aci_l3out_path_attachment`, `aci_l3out_path_attachment_secondary_ip`, `aci_l3out_vpc_member`, and
  `aci_l3out_floating_svi` are **classic (SDKv2)** resources: enum validation errors surface as
  `expected X to be one of [...], got ...`, and the floating SVI's dynamic-path relation is a repeatable
  `relation_l3ext_rs_dyn_path_att { … }` block (a `TypeSet`), not a typed `relation_to_*` attribute —
  confirmed against the live provider schema.
- `aci_l3out_node_sid_profile` is a **migrated (plugin-framework)** resource: `annotations` / `tags` are
  typed `{key, value}` lists, assigned with `=`, not HCL blocks — confirmed against the live provider
  schema.
- Two different "enabled" vocabularies coexist on this module's resources: the path attachment / floating
  SVI's `autostate` and `ipv6_dad`, and the secondary IP's `dhcp_relay`, render to lowercase
  `"enabled"`/`"disabled"`; the floating SVI's `relation_l3ext_rs_dyn_path_att` block's `forged_transmit`,
  `mac_change`, and `promiscuous_mode` render to capitalized `"Enabled"`/`"Disabled"`. Neither uses the
  bridge-domain family's `"yes"`/`"no"` convention. This module renders each to the exact case the live
  schema expects.
- `aci_l3out_floating_svi` and `aci_l3out_loopback_interface_profile` / `aci_l3out_node_sid_profile` attach
  to the same region of the MIT as the keystone but are **not** its descendants: floating SVIs are siblings
  under the same Logical Interface Profile; loopback interface profiles attach to a fabric-node binding
  under the L3Out's node profile, a separate branch entirely. Each is wired from its own parent DN input,
  never derived from the path attachment's `id`.
- `node_sid_profiles[*].loopback_key` is enforced with a resource `lifecycle.precondition` (not a
  cross-variable `validation` block, to keep this module's stated `>= 1.3.0` Terraform floor) — an
  unmatched key fails at plan time with an actionable message rather than a raw "invalid index" error.
- `validate_relation_dn` (provider default `true`) fails apply if a referenced domain, enhanced LAG policy,
  or fabric-node binding DN is absent — fix the missing parent rather than disabling validation.

## Design decisions

- Per this module suite's composite convention, the keystone is `aci_l3out_path_attachment.this`; secondary
  IPs and vPC member addressing are `for_each` maps keyed by a stable natural key (never `count`), so
  inserting an entry never churns the set.
- Per this suite's scope convention, floating SVIs and loopback interface profiles — genuine siblings of the
  keystone in the ACI object model, not descendants — carry their own required parent DN inputs rather than
  being wired from `aci_l3out_path_attachment.this.id`.
- Per this suite's secure-by-default convention, the minimal call yields the provider's documented posture:
  `autostate` off (no protocol-driven port flapping), IPv6 DAD on, leaf-local encapsulation scope, an
  unconstrained target DSCP, and every VMM-domain posture flag on a floating SVI's dynamic-path relation
  (`forged_transmit`, `mac_change`, `promiscuous_mode`) off by default.
- Per this suite's type-is-the-contract convention, every enum (`if_inst_t`, `encap_scope`, `mode`,
  `target_dscp`) is validated at plan time, boolean-style knobs are surfaced as `bool` and rendered to the
  exact case the live schema expects, and `node_sid_profiles`'s `annotations`/`tags` are accepted as
  `{key = value}` maps and converted to the provider's list shape.
- Per this suite's identity convention, the path attachment `id` (its DN) is emitted first, followed by
  maps of child/sibling DNs, for downstream wiring.
