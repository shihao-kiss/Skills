---
name: generate-console-install-cmd
description: Generate the HyperBackup console install command from user-provided self-ip and fusedcluster-vip. Use when the user asks to generate/install console command, install.sh command, or mentions self-ip/fusedcluster-vip.
---

# Generate Console Install Command

## Goal

Given:

- `self-ip`
- `fusedcluster-vip`

Generate the full install command:

```bash
./install.sh --product=Enterprise --server-type=MASTER --server-mode=ALL --self-ip=<self-ip> --storage-ip=<self-ip> --fusedcluster-id=<last-octet-of-fusedcluster-vip> --fusedcluster-vip=<fusedcluster-vip> --mgm-type=ControlNode --clustertype=single
```

## Rules

- `storage-ip` **equals** `self-ip`.
- `fusedcluster-id` is the **last IPv4 octet** of `fusedcluster-vip`.
  - Example: `10.4.109.201` → `fusedcluster-id=201`

## Validation

- Ensure `self-ip` and `fusedcluster-vip` look like IPv4 addresses (`A.B.C.D`).
- Ensure the last octet of `fusedcluster-vip` is a number from 0 to 255.
- If validation fails, ask the user to re-provide the two values.

## Interaction

If the user did not provide both values, ask for:

- `self-ip` (e.g. `10.4.109.52`)
- `fusedcluster-vip` (e.g. `10.4.109.201`)

Then output **only one** final command line in a bash code block.

## Example

Input:

- self-ip: `10.4.109.52`
- fusedcluster-vip: `10.4.109.201`

Output:

```bash
./install.sh --product=Enterprise --server-type=MASTER --server-mode=ALL --self-ip=10.4.109.52 --storage-ip=10.4.109.52 --fusedcluster-id=201 --fusedcluster-vip=10.4.109.201 --mgm-type=ControlNode --clustertype=single
```

