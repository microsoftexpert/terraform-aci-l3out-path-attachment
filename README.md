# 💙 Cisco ACI **L3Out Path Attachment** Terraform Module

> Manage a Cisco ACI **L3Out path attachment** — the point where a Logical Interface Profile binds to a physical port, port-channel, or vPC-bundle interface path (class `l3extPathAttach`, DN `{logical_interface_profile_dn}/rspathL3OutAtt-[{target_dn}]`) — together with its secondary IPs, vPC member addressing, floating SVIs, and SR-MPLS loopback/node-SID profiles, as one typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-composite-8957E5)
![Resources](https://img.shields.io/badge/resources-6-2E7D32)

## 🧩 Overview

This module manages a Cisco ACI L3Out's physical-attachment surface as one coherent, secure-by-default unit:

- 🔌 **The path attachment** (`aci_l3out_path_attachment.this`) — binds the parent Logical Interface Profile to a physical port, port-channel, or vPC-bundle interface path, with its interface posture (`if_inst_t`, `encap`, `encap_scope`, `mode`, `mtu`, `autostate`, `ipv6_dad`, `target_dscp`).
- 🏷️ **Secondary IPs** (`aci_l3out_path_attachment_secondary_ip.this`) — additional addresses on the path, `for_each` over a typed `secondary_ips` map.
- 🔀 **vPC member addressing** (`aci_l3out_vpc_member.this`) — per-leg (side A/B) IP addressing when the path targets a vPC-bundle interface, `for_each` over a typed `vpc_members` map.
- 🛰️ **Floating SVIs** (`aci_l3out_floating_svi.this`) — the domain-floating alternative to a static path, on the same Logical Interface Profile, `for_each` over a typed `floating_svis` map with a typed `relation_l3ext_rs_dyn_path_att` dynamic-path block.
- 🔁 **SR-MPLS loopback interface profiles** (`aci_l3out_loopback_interface_profile.this`) — per-fabric-node loopback addressing for segment routing, `for_each` over a typed `loopback_interface_profiles` map.
- 🆔 **SR-MPLS node SID profiles** (`aci_l3out_node_sid_profile.this`) — segment IDs nested under this module's own loopback profiles, `for_each` over a typed `node_sid_profiles` map.

> 💡 **Why it matters:** the path attachment is where an L3Out stops being policy and starts being wires — get the interface type, encapsulation, and addressing right here and the rest of the L3Out's routing protocols (OSPF, BGP, static routes) have somewhere real to run.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  apic["Cisco APIC fabric (provider auth, out of band)"]:::ext
  l3out["terraform-aci-l3-outside"]:::sib
  dom["physical/VMM domain module"]:::sib
  lag["enhanced LAG policy module"]:::sib
  pa["terraform-aci-l3out-path-attachment (this module)"]:::this
  cls["aci_l3out_path_attachment - class l3extPathAttach"]:::keystone
  proto["terraform-aci-l3out-ospf / -bgp / -hsrp / -static-route"]:::sib

  apic -->|"provider configured by caller"| pa
  l3out -->|"logical_interface_profile_dn"| pa
  l3out -->|"fabric_node_dn (loopback profiles)"| pa
  dom -->|"tdn (floating SVI dynamic-path relation)"| pa
  lag -->|"enhanced_lag_policy_dn (optional)"| pa
  pa -->|"manages"| cls
  l3out -.->|"same L3Out, sibling routing protocols"| proto

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

The path attachment sits at the bottom of the L3Out's interface tree. It takes the Logical Interface Profile's DN (and, for loopback profiles, a fabric-node binding DN) from `terraform-aci-l3-outside`, and it is the last stop before real fabric ports/domains — nothing downstream consumes this module's output as a parent DN; its outputs are for audit and cross-reference.

## 🧬 What this module builds

```mermaid
graph TD
  lifp["logical_interface_profile_dn (required)"]:::in
  pa_in["l3out_path_attachment (target_dn, if_inst_t, posture)"]:::in
  sip_in["secondary_ips (map)"]:::in
  vpc_in["vpc_members (map)"]:::in
  fsvi_in["floating_svis (map + relation_l3ext_rs_dyn_path_att)"]:::in
  lbp_in["loopback_interface_profiles (map, own fabric_node_dn)"]:::in
  sid_in["node_sid_profiles (map, loopback_key)"]:::in

  pa["aci_l3out_path_attachment.this (keystone, l3extPathAttach)"]:::this
  sip["aci_l3out_path_attachment_secondary_ip.this[*] (l3extIp)"]:::this
  vpc["aci_l3out_vpc_member.this[*] (l3outVpcMember)"]:::this
  fsvi["aci_l3out_floating_svi.this[*] (l3extVirtualLIfP)"]:::this
  lbp["aci_l3out_loopback_interface_profile.this[*] (l3extLoopBackIfP)"]:::this
  sid["aci_l3out_node_sid_profile.this[*] (mplsNodeSidP)"]:::this

  oid["output: id (path attachment DN)"]:::out
  osip["output: secondary_ip_dns"]:::out
  ovpc["output: vpc_member_dns"]:::out
  ofsvi["output: floating_svi_dns"]:::out
  olbp["output: loopback_interface_profile_dns"]:::out
  osid["output: node_sid_profile_dns"]:::out

  lifp --> pa
  pa_in --> pa
  pa --> sip_in
  sip_in --> sip
  pa --> vpc_in
  vpc_in --> vpc
  lifp --> fsvi
  fsvi_in --> fsvi
  lbp_in --> lbp
  lbp --> sid_in
  sid_in --> sid

  pa --> oid
  sip --> osip
  vpc --> ovpc
  fsvi --> ofsvi
  lbp --> olbp
  sid --> osid

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_l3out_path_attachment` | `this` | 1 (keystone) | The path attachment binding the Logical Interface Profile to a physical/PC/vPC path (`l3extPathAttach`). |
| `aci_l3out_path_attachment_secondary_ip` | `this` | 0..n (`for_each secondary_ips`) | Secondary IPs on the path attachment (`l3extIp`). |
| `aci_l3out_vpc_member` | `this` | 0..n (`for_each vpc_members`) | Per-leg (side A/B) vPC addressing (`l3outVpcMember`). |
| `aci_l3out_floating_svi` | `this` | 0..n (`for_each floating_svis`) | Domain-floating SVI on the same Logical Interface Profile (`l3extVirtualLIfP`). |
| `aci_l3out_loopback_interface_profile` | `this` | 0..n (`for_each loopback_interface_profiles`) | SR-MPLS loopback addressing per fabric node (`l3extLoopBackIfP`). |
| `aci_l3out_node_sid_profile` | `this` | 0..n (`for_each node_sid_profiles`) | SR-MPLS Segment ID profile nested under a loopback profile (`mplsNodeSidP`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | `logical_interface_profile_dn` (required parent) plus per-entry `fabric_node_dn` on `loopback_interface_profiles` — both consumed as module variables, never provider config. |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`l3out_path_attachment.target_dn` and `.if_inst_t` are immutable.** Changing either forces replacement of the path attachment and everything created under it (secondary IPs, vPC member addressing).
- ℹ️ **Four of the six resources are classic (SDKv2)**: `aci_l3out_path_attachment`, `aci_l3out_path_attachment_secondary_ip`, `aci_l3out_vpc_member`, `aci_l3out_floating_svi`. Enum errors surface as `expected X to be one of [...], got ...`, and the floating SVI's dynamic-path relation is a repeatable `relation_l3ext_rs_dyn_path_att { … }` block (a `TypeSet`), not a typed `relation_to_*` attribute.
- ℹ️ **`aci_l3out_node_sid_profile` is migrated (plugin-framework)**: `annotations`/`tags` are typed `{ key, value }` lists, assigned with `=`.
- ⚠️ **Two "enabled" vocabularies coexist.** `autostate` / `ipv6_dad` / `dhcp_relay` render to lowercase `"enabled"`/`"disabled"`; the floating SVI's `forged_transmit`, `mac_change`, and `promiscuous_mode` render to capitalized `"Enabled"`/`"Disabled"`. This module renders each `bool` input to the exact case the live schema expects — neither uses the bridge-domain family's `"yes"`/`"no"` convention.
- ⚠️ **Floating SVIs and loopback profiles are siblings of the keystone, not descendants.** Floating SVIs attach to the same `logical_interface_profile_dn` as the path attachment; loopback interface profiles attach to a fabric-node binding under the L3Out's node profile — a different branch entirely. Neither is wired from `aci_l3out_path_attachment.this.id`.
- ℹ️ **`node_sid_profiles[*].loopback_key` is checked with a resource `lifecycle.precondition`**, not a cross-variable `validation` block — this keeps the module's stated Terraform floor at `>= 1.3.0` (cross-variable `validation` conditions require Terraform 1.9+).
- ⚠️ **`validate_relation_dn` (provider default `true`)** fails apply if a referenced domain, enhanced LAG policy, or fabric-node binding DN is absent — fix the missing parent rather than disabling validation.
- ℹ️ **Neither the keystone nor most of its siblings carry a `name` or `name_alias`.** `aci_l3out_path_attachment` and `aci_l3out_floating_svi` expose no `name_alias` in the live schema — identity comes from `target_dn`/`if_inst_t` or `node_dn`/`encap`, not a name. Only `secondary_ips`, `vpc_members`, `loopback_interface_profiles`, and `node_sid_profiles` entries expose `name_alias` (and `node_sid_profiles` alone exposes `name`).

## 🔑 Required APIC Roles & Privileges

Scope the caller's APIC login to the least privilege this module needs:

- Role `tenant-admin` (or a custom role with **l3-ext** / **tenant-networking** write privilege) scoped to the tenant's security domain, to create/modify the path attachment, its secondary IPs and vPC member addressing, floating SVIs, loopback interface profiles, and node SID profiles.
- **Read** on the parent Logical Interface Profile, the referenced fabric-node bindings, and any physical/VMM domain or enhanced LAG policy referenced by a floating SVI's dynamic-path relation.

The module never sees a credential — authentication is a provider/caller concern supplied out of band.

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the provider configured and authenticated by the caller.
- In production, the provider should be configured with `insecure = false` and proper CA trust — the provider's own default (`insecure = true`) is not a safe steady state.
- The parent Logical Interface Profile exists so the provider's DN validation passes.
- The physical port, port-channel, or vPC-bundle interface path targeted by `l3out_path_attachment.target_dn` exists in the fabric's access policies.
- Each fabric-node binding targeted by `loopback_interface_profiles[*].fabric_node_dn` exists.
- Any physical/VMM domain and enhanced LAG policy referenced by a floating SVI's dynamic-path relation exist.
- SR-MPLS must be enabled on the fabric and the L3Out for `loopback_interface_profiles` / `node_sid_profiles` to take operational effect.

## 📁 Module Structure

```
terraform-aci-l3out-path-attachment/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # path attachment + child/sibling maps — deeply typed, secure defaults, heredoc schema
├── main.tf          # aci_l3out_path_attachment.this (keystone) + 5 for_each child/sibling resources
├── outputs.tf        # id (the DN) first, then child/sibling DN maps
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "l3out_path_attachment" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3out-path-attachment.git?ref=v1.0.0"

  logical_interface_profile_dn = module.l3_outside.logical_interface_profile_dns["leaf101-102"]

  l3out_path_attachment = {
    target_dn = "topology/pod-1/paths-101/pathep-[eth1/1]"
    if_inst_t = "l3-port"
    addr      = "192.0.2.1/30"
  }
}

output "path_attachment_dn" {
  value = module.l3out_path_attachment.id
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `logical_interface_profile_dn` | string (DN) | terraform-aci-l3-outside |
| `l3out_path_attachment` | `object({...})` | caller |
| `secondary_ips` | `map(object({...}))` | caller |
| `vpc_members` | `map(object({...}))` | caller |
| `floating_svis` | `map(object({...}))` | caller (`tdn` from a physical/VMM domain module) |
| `loopback_interface_profiles` | `map(object({...}))` | caller (`fabric_node_dn` from terraform-aci-l3-outside) |
| `node_sid_profiles` | `map(object({...}))` | caller |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Path attachment DN (`{logical_interface_profile_dn}/rspathL3OutAtt-[{target_dn}]`) | audits / downstream reference |
| `target_dn` | The interface path DN the attachment targets | audits |
| `secondary_ip_dns` | Map of `secondary_ips` key → secondary IP DN | audits / downstream reference |
| `vpc_member_dns` | Map of `vpc_members` key → vPC member DN | audits |
| `floating_svi_dns` | Map of `floating_svis` key → floating SVI DN | audits / downstream reference |
| `loopback_interface_profile_dns` | Map of `loopback_interface_profiles` key → loopback interface profile DN | node-SID wiring, audits |
| `node_sid_profile_dns` | Map of `node_sid_profiles` key → node SID profile DN | audits |

## 📚 Example Library

<details><summary><strong>1 · Minimal — a routed physical port attachment</strong></summary>

```hcl
module "l3out_path_attachment" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3out-path-attachment.git?ref=v1.0.0"

  logical_interface_profile_dn = "uni/tn-core-prod/out-internet/lnodep-border-leafs/lifp-to-isp"

  l3out_path_attachment = {
    target_dn = "topology/pod-1/paths-101/pathep-[eth1/47]"
    if_inst_t = "l3-port"
    addr      = "192.0.2.1/30"
  }
}
```

> 💡 The minimal call creates only the path attachment. `autostate` stays off and `ipv6_dad` stays on — the provider's documented conservative posture — and no secondary IPs, vPC addressing, floating SVIs, or SR-MPLS profiles are created.
</details>

<details><summary><strong>2 · A routed sub-interface with a dedicated encapsulation</strong></summary>

```hcl
module "l3out_path_attachment" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3out-path-attachment.git?ref=v1.0.0"

  logical_interface_profile_dn = "uni/tn-core-prod/out-internet/lnodep-border-leafs/lifp-to-isp"

  l3out_path_attachment = {
    target_dn = "topology/pod-1/paths-101/pathep-[eth1/47]"
    if_inst_t = "sub-interface"
    encap     = "vlan-500"
    addr      = "192.0.2.5/30"
  }
}
```

> ℹ️ `sub-interface` carves a single physical port into multiple L3Out attachments by `encap` (VLAN) — useful for one physical uplink serving several L3Outs.
</details>

<details><summary><strong>3 · An SVI attachment on a port-channel</strong></summary>

```hcl
module "l3out_path_attachment" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3out-path-attachment.git?ref=v1.0.0"

  logical_interface_profile_dn = "uni/tn-core-prod/out-mpls/lnodep-border-leafs/lifp-to-pe"

  l3out_path_attachment = {
    target_dn = "topology/pod-1/paths-101/pathep-[po-to-pe]"
    if_inst_t = "ext-svi"
    encap     = "vlan-600"
    addr      = "10.10.10.1/30"
    mode      = "regular"
  }
}
```

> ℹ️ `ext-svi` is required for a routed switched-virtual-interface attachment (e.g. onto a port-channel bundle).
</details>

<details><summary><strong>4 · A vPC-bundle attachment with per-leg addressing</strong></summary>

```hcl
module "l3out_path_attachment" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3out-path-attachment.git?ref=v1.0.0"

  logical_interface_profile_dn = "uni/tn-core-prod/out-internet/lnodep-border-leafs/lifp-to-isp"

  l3out_path_attachment = {
    target_dn = "topology/pod-1/protpaths-101-102/pathep-[vpc-to-isp]"
    if_inst_t = "ext-svi"
    encap     = "vlan-500"
    addr      = "192.0.2.9/29"
  }

  vpc_members = {
    "A" = { side = "A", addr = "192.0.2.10/29" }
    "B" = { side = "B", addr = "192.0.2.11/29" }
  }
}
```

> ⚠️ `vpc_members` is only meaningful when `target_dn` addresses a `protpaths-*` (vPC-bundle) interface path — a single-leaf `paths-*` path has no side A/B.
</details>

<details><summary><strong>5 · Secondary IPs for a multi-subnet uplink</strong></summary>

```hcl
module "l3out_path_attachment" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3out-path-attachment.git?ref=v1.0.0"

  logical_interface_profile_dn = "uni/tn-core-prod/out-internet/lnodep-border-leafs/lifp-to-isp"

  l3out_path_attachment = {
    target_dn = "topology/pod-1/paths-101/pathep-[eth1/47]"
    if_inst_t = "l3-port"
    addr      = "192.0.2.1/30"
  }

  secondary_ips = {
    "192.0.2.17/30" = { addr = "192.0.2.17/30" }
    "192.0.2.21/30" = { addr = "192.0.2.21/30", description = "Secondary transit block" }
  }
}
```

> 💡 `secondary_ips` is keyed by the address itself — a stable natural key that never churns the set when adding or removing one.
</details>

<details><summary><strong>6 · A DHCP relay secondary address</strong></summary>

```hcl
module "l3out_path_attachment" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3out-path-attachment.git?ref=v1.0.0"

  logical_interface_profile_dn = "uni/tn-core-prod/out-branch/lnodep-border-leafs/lifp-to-branch"

  l3out_path_attachment = {
    target_dn = "topology/pod-1/paths-102/pathep-[eth1/10]"
    if_inst_t = "l3-port"
    addr      = "10.20.0.1/30"
  }

  secondary_ips = {
    "10.20.0.5/30" = { addr = "10.20.0.5/30", dhcp_relay = true }
  }
}
```

> ℹ️ `dhcp_relay = true` marks the secondary address as a DHCP relay gateway, rendered to the provider's `"enabled"` string.
</details>

<details><summary><strong>7 · Target DSCP marking and a fixed MTU</strong></summary>

```hcl
module "l3out_path_attachment" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3out-path-attachment.git?ref=v1.0.0"

  logical_interface_profile_dn = "uni/tn-core-prod/out-internet/lnodep-border-leafs/lifp-to-isp"

  l3out_path_attachment = {
    target_dn   = "topology/pod-1/paths-101/pathep-[eth1/47]"
    if_inst_t   = "l3-port"
    addr        = "192.0.2.1/30"
    target_dscp = "EF"
    mtu         = "1500"
  }
}
```

> 🔒 `mtu` accepts `"inherit"` (the safe default) or a decimal string 576-9216, validated at plan time — mismatched MTU across a routed link is a common source of silent fragmentation.
</details>

<details><summary><strong>8 · A floating SVI on a physical domain</strong></summary>

```hcl
module "l3out_path_attachment" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3out-path-attachment.git?ref=v1.0.0"

  logical_interface_profile_dn = "uni/tn-core-prod/out-internet/lnodep-border-leafs/lifp-to-isp"

  l3out_path_attachment = {
    target_dn = "topology/pod-1/paths-101/pathep-[eth1/47]"
    if_inst_t = "l3-port"
    addr      = "192.0.2.1/30"
  }

  floating_svis = {
    "floating-1" = {
      node_dn = "topology/pod-1/node-101"
      encap   = "vlan-700"
      addr    = "10.30.0.1/29"
      relation_l3ext_rs_dyn_path_att = [
        { tdn = "uni/phys-external-uplinks", floating_address = "10.30.0.2/29" }
      ]
    }
  }
}
```

> ℹ️ A floating SVI is a sibling of the path attachment on the same Logical Interface Profile, not a child of it — it is wired from `logical_interface_profile_dn` directly.
</details>

<details><summary><strong>9 · A floating SVI on a VMM domain with restricted forwarding posture</strong></summary>

```hcl
module "l3out_path_attachment" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3out-path-attachment.git?ref=v1.0.0"

  logical_interface_profile_dn = "uni/tn-core-prod/out-internet/lnodep-border-leafs/lifp-to-isp"

  l3out_path_attachment = {
    target_dn = "topology/pod-1/paths-101/pathep-[eth1/47]"
    if_inst_t = "l3-port"
    addr      = "192.0.2.1/30"
  }

  floating_svis = {
    "floating-vmm" = {
      node_dn = "topology/pod-1/node-101"
      encap   = "vlan-701"
      relation_l3ext_rs_dyn_path_att = [
        {
          tdn               = "uni/vmmp-VMware/dom-prod-vds"
          floating_address  = "10.30.1.2/29"
          forged_transmit   = false
          mac_change         = false
          promiscuous_mode  = false
        }
      ]
    }
  }
}
```

> 🔒 `forged_transmit`, `mac_change`, and `promiscuous_mode` default to `false` (rendered to `"Disabled"`) — this suite's secure-by-default convention for VMM-domain forwarding posture. Enable only what a specific floating workload genuinely requires.
</details>

<details><summary><strong>10 · SR-MPLS loopback interface profiles per fabric node</strong></summary>

```hcl
module "l3out_path_attachment" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3out-path-attachment.git?ref=v1.0.0"

  logical_interface_profile_dn = "uni/tn-core-prod/out-mpls-core/lnodep-border-leafs/lifp-to-pe"

  l3out_path_attachment = {
    target_dn = "topology/pod-1/paths-101/pathep-[eth1/1]"
    if_inst_t = "l3-port"
    addr      = "10.40.0.1/30"
  }

  loopback_interface_profiles = {
    "leaf-101" = {
      fabric_node_dn = "uni/tn-core-prod/out-mpls-core/lnodep-border-leafs/rsnodeL3OutAtt-[topology/pod-1/node-101]"
      addr           = "10.40.255.101"
    }
    "leaf-102" = {
      fabric_node_dn = "uni/tn-core-prod/out-mpls-core/lnodep-border-leafs/rsnodeL3OutAtt-[topology/pod-1/node-102]"
      addr           = "10.40.255.102"
    }
  }
}
```

> ⚠️ Each `loopback_interface_profiles` entry carries its own `fabric_node_dn` — a sibling reference under the L3Out's node profile, not derived from the keystone's DN.
</details>

<details><summary><strong>11 · SR-MPLS node SID profiles nested under the loopback profiles</strong></summary>

```hcl
module "l3out_path_attachment" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3out-path-attachment.git?ref=v1.0.0"

  logical_interface_profile_dn = "uni/tn-core-prod/out-mpls-core/lnodep-border-leafs/lifp-to-pe"

  l3out_path_attachment = {
    target_dn = "topology/pod-1/paths-101/pathep-[eth1/1]"
    if_inst_t = "l3-port"
    addr      = "10.40.0.1/30"
  }

  loopback_interface_profiles = {
    "leaf-101" = {
      fabric_node_dn = "uni/tn-core-prod/out-mpls-core/lnodep-border-leafs/rsnodeL3OutAtt-[topology/pod-1/node-101]"
      addr           = "10.40.255.101"
    }
  }

  node_sid_profiles = {
    "leaf-101-sid" = {
      loopback_key     = "leaf-101"
      segment_id       = "16101"
      loopback_address = "10.40.255.101"
    }
  }
}
```

> 🔒 `node_sid_profiles[*].loopback_key` is checked with a `lifecycle.precondition` — an unmatched key fails at plan time with an actionable message instead of a raw index error.
</details>

<details><summary><strong>12 · Metadata tagging on a node SID profile</strong></summary>

```hcl
module "l3out_path_attachment" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3out-path-attachment.git?ref=v1.0.0"

  logical_interface_profile_dn = "uni/tn-core-prod/out-mpls-core/lnodep-border-leafs/lifp-to-pe"

  l3out_path_attachment = {
    target_dn = "topology/pod-1/paths-101/pathep-[eth1/1]"
    if_inst_t = "l3-port"
    addr      = "10.40.0.1/30"
  }

  loopback_interface_profiles = {
    "leaf-101" = {
      fabric_node_dn = "uni/tn-core-prod/out-mpls-core/lnodep-border-leafs/rsnodeL3OutAtt-[topology/pod-1/node-101]"
      addr           = "10.40.255.101"
    }
  }

  node_sid_profiles = {
    "leaf-101-sid" = {
      loopback_key = "leaf-101"
      segment_id   = "16101"
      name         = "leaf-101-sr-sid"
      annotations  = { "cost-center" = "CC-4021" }
      tags         = { "tier" = "gold" }
    }
  }
}
```

> ℹ️ `annotations` / `tags` on `node_sid_profiles` are given as ergonomic `{ key = value }` maps and converted to the provider's `[{key, value}]` list shape, mirroring this suite's tenant/bridge-domain metadata convention.
</details>

<details><summary><strong>13 · Least-privilege operating model (documentation variant)</strong></summary>

```hcl
# Configure the provider with a login scoped to L3Out/tenant-networking
# management only — not a fabric-wide admin — for day-2 changes.
provider "aci" {
  # username    = "svc-l3ext-admin"    # a tenant-admin role, write-scoped to
  #                                     # this tenant's security domain
  # private_key = var.apic_private_key  # signature auth avoids login-rate limits
  # cert_name   = "terraform-cert"
  # url         = "https://apic.example.com"
  # insecure    = false
}

module "l3out_path_attachment" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3out-path-attachment.git?ref=v1.0.0"

  logical_interface_profile_dn = "uni/tn-core-prod/out-internet/lnodep-border-leafs/lifp-to-isp"

  l3out_path_attachment = {
    target_dn = "topology/pod-1/paths-101/pathep-[eth1/47]"
    if_inst_t = "l3-port"
  }
}
```

> 🔒 Attaching an L3Out interface is a networking-scoped action; delegate ongoing management to a `tenant-admin` role scoped to the tenant's security domain. Prefer signature-based (X.509) auth for automation to avoid APIC login-rate thresholds.
</details>

<details><summary><strong>14 · Many path attachments from one definition (caller-side for_each)</strong></summary>

```hcl
locals {
  path_attachments = {
    "border-1" = {
      logical_interface_profile_dn = "uni/tn-core-prod/out-internet/lnodep-border-leafs/lifp-to-isp"
      target_dn                    = "topology/pod-1/paths-101/pathep-[eth1/47]"
      addr                          = "192.0.2.1/30"
    }
    "border-2" = {
      logical_interface_profile_dn = "uni/tn-core-prod/out-internet/lnodep-border-leafs/lifp-to-isp2"
      target_dn                    = "topology/pod-1/paths-102/pathep-[eth1/47]"
      addr                          = "192.0.2.5/30"
    }
  }
}

module "l3out_path_attachments" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-l3out-path-attachment.git?ref=v1.0.0"
  for_each = local.path_attachments

  logical_interface_profile_dn = each.value.logical_interface_profile_dn
  l3out_path_attachment = {
    target_dn = each.value.target_dn
    if_inst_t = "l3-port"
    addr      = each.value.addr
  }
}

output "path_attachment_dns" {
  value = { for k, m in module.l3out_path_attachments : k => m.id }
}
```

> 💡 Instantiate the module with `for_each` to manage a fleet of border-leaf attachments from a single, auditable map.
</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — tenant → VRF → L3Out → path attachment → OSPF</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) The keystone tenant.
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod" }
}

# 2) A VRF in the tenant.
module "vrf" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-vrf.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  vrf       = { name = "core-vrf" }
}

# 3) The L3Out — node profile, interface profile, and fabric-node bindings.
module "l3_outside" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-l3-outside.git?ref=v1.0.0"
  tenant_dn = module.tenant.id

  l3_outside = { name = "internet", relation_to_vrf = { vrf_name = "core-vrf" } }

  logical_node_profiles = {
    "border-leafs" = { name = "border-leafs" }
  }
  logical_interface_profiles = {
    "to-isp" = { name = "to-isp", logical_node_profile_key = "border-leafs" }
  }
  logical_node_to_fabric_nodes = {
    "leaf-101" = { logical_node_profile_key = "border-leafs", fabric_node_dn = "topology/pod-1/node-101", router_id = "10.0.0.101" }
  }
}

# 4) The path attachment binding the interface profile to a physical port.
module "l3out_path_attachment" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3out-path-attachment.git?ref=v1.0.0"

  logical_interface_profile_dn = module.l3_outside.logical_interface_profile_dns["to-isp"]

  l3out_path_attachment = {
    target_dn = "topology/pod-1/paths-101/pathep-[eth1/47]"
    if_inst_t = "l3-port"
    addr      = "192.0.2.1/30"
  }
}

# 5) OSPF turned on for the same L3Out and interface profile.
module "l3out_ospf" {
  source        = "git::https://github.com/microsoftexpert/terraform-aci-l3out-ospf.git?ref=v1.0.0"
  l3_outside_dn = module.l3_outside.id

  ospf_interface_profiles = {
    "to-isp" = { logical_interface_profile_dn = module.l3_outside.logical_interface_profile_dns["to-isp"] }
  }
}

output "path_attachment_dn" { value = module.l3out_path_attachment.id }
```

> 🏗️ One tenant in; a fully-wired, routed L3Out uplink out. The L3Out module supplies the Logical Interface Profile DN this module attaches to, and the same interface profile is wired into OSPF alongside it — the path attachment and the routing protocol share the same Logical Interface Profile DN, never each other's DN.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `logical_interface_profile_dn` | `string` | ✅ | — | DN of the parent Logical Interface Profile. |
| `l3out_path_attachment` | `object({...})` | ✅ | — | `target_dn` + `if_inst_t` (required, immutable) plus interface posture and metadata. |
| `secondary_ips` | `map(object({...}))` | ➖ | `{}` | Secondary IPs on the path attachment, keyed by address. |
| `vpc_members` | `map(object({...}))` | ➖ | `{}` | Per-leg vPC addressing, keyed by side (A/B). |
| `floating_svis` | `map(object({...}))` | ➖ | `{}` | Floating SVIs on the same Logical Interface Profile. |
| `loopback_interface_profiles` | `map(object({...}))` | ➖ | `{}` | SR-MPLS loopback profiles, each with its own `fabric_node_dn`. |
| `node_sid_profiles` | `map(object({...}))` | ➖ | `{}` | SR-MPLS node SID profiles, each selecting a `loopback_key`. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "logical_interface_profile_dn" {
  type = string
  # validation: uni/tn-{tenant}/out-{l3out}/lnodep-{node-profile}/lifp-{interface-profile}
}

variable "l3out_path_attachment" {
  type = object({
    target_dn   = string                                     # REQUIRED, immutable (force-new)
    if_inst_t   = string                                     # REQUIRED, immutable — ext-svi | l3-port | sub-interface | unspecified
    addr        = optional(string, null)
    encap       = optional(string, "unknown")
    encap_scope = optional(string, "local")                  # ctx | local
    mode        = optional(string, "regular")                # native | regular | untagged
    mac         = optional(string, null)
    mtu         = optional(string, "inherit")                 # "inherit" or "576".."9216"
    autostate   = optional(bool, false)
    ipv6_dad    = optional(bool, true)
    ll_addr     = optional(string, null)
    target_dscp = optional(string, "unspecified")             # AF11-AF43 | CS0-CS7 | EF | VA | unspecified
    annotation  = optional(string, "orchestrator:terraform")
    description = optional(string, null)
  })
}

variable "secondary_ips" {
  type = map(object({
    addr        = string                                     # REQUIRED
    dhcp_relay  = optional(bool, false)
    ipv6_dad    = optional(bool, true)
    description = optional(string, null)
    name_alias  = optional(string, null)
    annotation  = optional(string, "orchestrator:terraform")
  }))
  default = {}
}

variable "vpc_members" {
  type = map(object({
    side        = string                                     # REQUIRED — A | B
    addr        = optional(string, null)
    ll_addr     = optional(string, null)
    ipv6_dad    = optional(bool, true)
    description = optional(string, null)
    name_alias  = optional(string, null)
    annotation  = optional(string, "orchestrator:terraform")
  }))
  default = {}
}

variable "floating_svis" {
  type = map(object({
    node_dn     = string                                     # REQUIRED
    encap       = string                                     # REQUIRED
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
      tdn                    = string                          # REQUIRED
      floating_address       = string                          # REQUIRED
      forged_transmit        = optional(bool, false)
      mac_change             = optional(bool, false)
      promiscuous_mode       = optional(bool, false)
      enhanced_lag_policy_dn = optional(string, null)
      encap                  = optional(string, null)
    })), [])
  }))
  default = {}
}

variable "loopback_interface_profiles" {
  type = map(object({
    fabric_node_dn = string                                   # REQUIRED
    addr           = string                                   # REQUIRED
    description    = optional(string, null)
    name_alias     = optional(string, null)
    annotation     = optional(string, "orchestrator:terraform")
  }))
  default = {}
}

variable "node_sid_profiles" {
  type = map(object({
    loopback_key     = string                                 # REQUIRED — key into loopback_interface_profiles
    segment_id       = string                                 # REQUIRED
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
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Path attachment Distinguished Name | Primary output. |
| `target_dn` | Interface path DN the attachment targets | Composition / audit. |
| `secondary_ip_dns` | Map of `secondary_ips` key → DN | Empty map if none configured. |
| `vpc_member_dns` | Map of `vpc_members` key → DN | Empty map if none configured. |
| `floating_svi_dns` | Map of `floating_svis` key → DN | Empty map if none configured. |
| `loopback_interface_profile_dns` | Map of `loopback_interface_profiles` key → DN | Empty map if none configured. |
| `node_sid_profile_dns` | Map of `node_sid_profiles` key → DN | Empty map if none configured. |

## 🧠 Architecture Notes

- **One keystone, five siblings/children.** `aci_l3out_path_attachment.this` is the only resource addressed without a `for_each`. Secondary IPs and vPC member addressing are true children (created under the path attachment's own DN); floating SVIs and loopback interface profiles are siblings that attach elsewhere in the same region of the MIT and are wired from their own parent DN inputs — keeping the DN-composition rules explicit rather than implied.
- **Two-level nesting for SR-MPLS.** `node_sid_profiles` nests under `loopback_interface_profiles` entries created in this same module, via a `loopback_key` string rather than a direct object reference — this keeps both collections as flat, independently-addressable `for_each` maps while still expressing the real parent/child relationship. A `lifecycle.precondition` on the node SID resource turns a mistyped key into an actionable plan-time error.
- **Two enable-flag vocabularies, rendered exactly.** The provider is inconsistent across this module's own resources — `autostate`/`ipv6_dad`/`dhcp_relay` want lowercase `"enabled"`/`"disabled"`, while the floating SVI's dynamic-path relation wants capitalized `"Enabled"`/`"Disabled"`. Every `bool` input is rendered to the exact string the live schema expects at that specific attribute.
- **Immutable identity.** `l3out_path_attachment.target_dn` and `.if_inst_t` are both force-new — changing either replaces the attachment (and, server-side, its secondary IPs and vPC addressing).
- **Secure by omission.** The minimal call preserves the provider's conservative defaults (`autostate` off, `ipv6_dad` on, unconstrained DSCP) and creates no secondary IPs, vPC addressing, floating SVIs, or SR-MPLS profiles.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `l3out_path_attachment.autostate` | `false` (`"disabled"`) — the port does not auto-flap with protocol state | Set `true` where auto-recovery on protocol restoration is genuinely wanted. |
| `l3out_path_attachment.ipv6_dad` / `floating_svis[*].ipv6_dad` | `true` (`"enabled"`) — duplicate-address detection stays on | Set `false` only where DAD is known to conflict with the upstream device. |
| `l3out_path_attachment.encap_scope` / `floating_svis[*].encap_scope` | `"local"` — leaf-local scope, narrower than fabric/VRF-wide `"ctx"` | Set `"ctx"` explicitly when VRF-wide encapsulation reuse is required. |
| `floating_svis[*].relation_l3ext_rs_dyn_path_att[*].forged_transmit` / `.mac_change` / `.promiscuous_mode` | `false` (`"Disabled"`) — no permissive VMM-domain forwarding posture by default | Enable only the specific posture a floating workload genuinely requires. |
| `l3out_path_attachment.annotation` / `node_sid_profiles[*].annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker; do not blank it. |
| `node_sid_profiles[*].annotations` / `.tags` | `{}` — no user metadata managed, no spurious diffs | Populate the maps explicitly. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — this module carries no secret material; credentials are provider config. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves all seven object/map types, runs every enum and MTU/DN-format validation, evaluates the `node_sid_profiles` `lifecycle.precondition` expressions, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): DN validation of `fabric_node_dn` / domain / enhanced-LAG-policy relations (server-side `validate_relation_dn`), APIC-side interface-existence checks, vPC-bundle-vs-single-leaf path consistency, and the computed DNs returned as outputs.

## 💬 Example Output

```text
$ terraform output
id                               = "uni/tn-core-prod/out-internet/lnodep-border-leafs/lifp-to-isp/rspathL3OutAtt-[topology/pod-1/paths-101/pathep-[eth1/47]]"
target_dn                        = "topology/pod-1/paths-101/pathep-[eth1/47]"
secondary_ip_dns                 = {}
vpc_member_dns                   = {}
floating_svi_dns                 = {}
loopback_interface_profile_dns   = {}
node_sid_profile_dns             = {}
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `logical_interface_profile_dn must be a logical interface profile DN of the form ...` | The supplied DN doesn't match `uni/tn-{tenant}/out-{l3out}/lnodep-{node-profile}/lifp-{interface-profile}` | Pass the interface profile's actual DN (e.g. `module.l3_outside.logical_interface_profile_dns[...]`). |
| `l3out_path_attachment.if_inst_t must be one of: ext-svi, l3-port, sub-interface, unspecified` | Typo or unsupported interface type | Use one of the four documented values. |
| `l3out_path_attachment.mtu must be "inherit" or a decimal string from 576 to 9216` | `mtu` out of range or non-numeric | Use `"inherit"` or a value in range. |
| `node_sid_profiles["..."].loopback_key ("...") does not match any key in loopback_interface_profiles` | `loopback_key` references a key that doesn't exist in `loopback_interface_profiles` | Fix the key, or add the missing `loopback_interface_profiles` entry. |
| Changing `target_dn` or `if_inst_t` wants to destroy/recreate the path attachment | Both are immutable (force-new) | Treat the change as a migration; expect secondary IPs and vPC addressing to be replaced with it. |
| Apply fails validating a floating SVI's domain/LAG-policy relation | `relation_l3ext_rs_dyn_path_att[*].tdn` or `.enhanced_lag_policy_dn` targets an object that does not exist | Create the domain/policy first (or in the same apply); do not disable `validate_relation_dn`. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_l3out_path_attachment`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/l3out_path_attachment)
- Cisco ACI provider — [`aci_l3out_path_attachment_secondary_ip`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/l3out_path_attachment_secondary_ip)
- Cisco ACI provider — [`aci_l3out_vpc_member`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/l3out_vpc_member)
- Cisco ACI provider — [`aci_l3out_floating_svi`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/l3out_floating_svi)
- Cisco ACI provider — [`aci_l3out_loopback_interface_profile`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/l3out_loopback_interface_profile)
- Cisco ACI provider — [`aci_l3out_node_sid_profile`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/l3out_node_sid_profile)
- Cisco APIC object model — classes `l3extPathAttach`, `l3extIp`, `l3outVpcMember`, `l3extVirtualLIfP`, `l3extLoopBackIfP`, `mplsNodeSidP`.
- Sibling modules: `terraform-aci-l3-outside`, `terraform-aci-l3out-ospf`, `terraform-aci-l3out-bgp`, `terraform-aci-l3out-hsrp`, `terraform-aci-l3out-bfd`, `terraform-aci-l3out-static-route`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
