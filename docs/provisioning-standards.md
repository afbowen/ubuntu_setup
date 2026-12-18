# Ubuntu provisioning standards findings

The pinned [Engineering Standards](https://github.com/afbowen/eng-standards/blob/de3c731838d6cc3e82a652cc644ce46419c6dba8/STANDARDS.md#deployment-and-security)
recommend Ansible for repeatable host provisioning and require versioned
deployment inputs, authorization, verification and recovery. The following
gaps emerged during the Ubuntu 22.04 setup reconciliation. These are proposals
for review in the engineering standards repository.

| Area | Proposed shared convention |
| --- | --- |
| Scope and targets | Define post-install provisioning separately from OS imaging/autoinstall. Declare supported Ubuntu releases and architectures, target identity, and profiles such as laptop, headless server, and lab/edge host. Validate target and profile before mutations. |
| Implementation | Prefer Ansible roles for reusable baseline packages and system configuration, inventory/group variables for machine types, and explicit per-host overrides. Use the same roles for local connection and SSH. Keep native shell or SDK bootstrap helpers where a vendor tool or interactive desktop requirement benefits from them. |
| Identity and configuration | Run user configuration as the intended user and system tasks with scoped privilege. Separate common defaults from non-secret inventory and private configuration. Use an approved secret store. Keep mutable app settings and histories local. |
| Lifecycle | Support a preview/check mode and reruns. Use package-manager state, managed configuration fragments and backups of replaced files. Declare when a reboot, login, or explicit service activation is needed. Document recovery and removal of managed changes. |
| Inputs | Declare APT distribution sources, external package versions and provenance, toolchain versions, Ansible collection/role pins, and dependency locks as appropriate. Define a policy for rolling vendor/security updates and end-of-life releases. |
| Verification | Run syntax and dry-run or fixture checks offline. Verify install and repeat install on a clean authorized VM for each supported profile. Capture target release/architecture, revision, package/role versions, outcomes and outstanding manual or hardware acceptance. Treat device access and remote service operation as explicitly authorized steps. |

A pilot Ansible migration can start with common Ubuntu packages and user/system
configuration, preserving the existing Bash entry points while validating the
headless and GNOME laptop profiles. Shared lab and edge-machine roles can build
on the same baseline once their host ownership, networking, service and device
access requirements are established.
