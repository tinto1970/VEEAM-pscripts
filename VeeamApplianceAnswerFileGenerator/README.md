# Veeam Appliance v13 – Unattended Answer File Generator

A single-page web tool that builds the files needed to install the **Veeam Software Appliance** and the **Veeam Infrastructure Appliance** (v13) in **unattended mode**, without hand-editing JSON and cloud-init YAML.

You fill in a form (appliance type, accounts, MFA, network, NTP, domain, users and API keys). The page validates the input against the rules in the Veeam documentation, previews every file and downloads them, including a ready-to-mount `seed.iso` with the `CIDATA` label.

![Screenshot](screenshot.png)

**Online version:** https://claude.ai/artifact/M6hHK7f8x4uSjZYRpBHmAZ
**Offline:** download [`index.html`](index.html) and open it in any modern browser. It needs no installation, no server and no Internet connection.

> Everything runs in your browser. No data is sent anywhere.

## Supported scenarios

| Appliance | Autoinstall file | Notes |
|---|---|---|
| Veeam Software Appliance (Backup & Replication server) | `veeam-vbr-autoinstall.json` | Full answer file: accounts, NTP, domain join, users, API keys, license, High Availability, RMM data collection |
| Veeam Software Appliance (Enterprise Manager) | `veeam-em-autoinstall.json` | Only the common sections (accounts, NTP, users). The official documentation does not publish a dedicated parameter table for EM, so verify before use |
| Veeam Infrastructure Appliance | `veeam-proxy-autoinstall.json` | Roles: `vbproxy` (Infrastructure Server, default), `vbproxy` with iSCSI/FC/NVMe-oF, `veeam-lhr` (Hardened Repository). `is_singledisk` option |

`install_mode` can be `install` (erases all disks) or `reinstall` (reinstalls the OS and keeps the data disk).

## Delivery methods

| Method | Use it for | What you get |
|---|---|---|
| **CIDATA ISO** | Virtual machines | `seed.iso` (ISO 9660 + Joliet, volume label `CIDATA`) to mount on the VM's second CD/DVD drive |
| **CIDATA USB drive** | Physical servers | The files to copy to the root of a FAT32 USB drive labelled `CIDATA` |
| **vSphere guestinfo** | vSphere VMs and the OVA | Base64 values for `guestinfo.userdata` and `guestinfo.metadata`, plus ready-to-run PowerCLI and govc scripts. The static network goes into `meta-data` under `network:` |

The Stage 1 autoinstall file can be left out when you deploy the OVA, or when you only need to repeat the initial configuration (troubleshooting).

## Generated files

| File | Content |
|---|---|
| `veeam-*-autoinstall.json` | Stage 1: `install_mode` and, for the Infrastructure Appliance, `is_singledisk` |
| `user-data` | `#cloud-config` with the time zone and the answer file JSON written to `/opt/veeam/hostmanager/veeamhostmanager-init.cfg`, indented by 6 spaces as the documentation requires |
| `meta-data` | `instance-id` and the optional `local-hostname` |
| `network-config` | cloud-init network config v2: one section per adapter, matched by MAC address, IPv4/IPv6 addresses, default gateways, DNS servers |
| `seed.iso` | The files above in an ISO with the `CIDATA` label, built in the browser |
| `build-iso.sh` | Equivalent `xorriso` command, if you prefer to build the ISO on Linux or WSL |
| `guestinfo.*.base64.txt`, `guestinfo-parameters.txt`, `guestinfo-powercli.ps1`, `guestinfo-govc.sh` | vSphere guestinfo mode only |

**Download all (.zip)** bundles every file, the ISO and a `README.txt` with the deployment steps.

## Features

- **Answer file parameters:** `veeamadmin`, `veeamso` (with recovery token), `ntp`, `domain` (one-time password or Kerberos ccache), additional `users` with `vbrRoles`, `apiKeys` with scopes, `applianceRole`, `highAvailability`, `externalManagersInstallation`, `vbrLicense` (Base64 from a `.lic` file).
- **Generators:** passwords that meet the complexity rules, MFA secret keys (16-character Base32), recovery tokens (GUID) and API keys (`vhmk_` + 64 hex characters).
- **MFA QR codes:** for each MFA secret key the page shows the `otpauth://` QR code (TOTP, SHA1, 6 digits, 30 s), ready to scan with an authenticator app before the first sign-in.
- **Password hashing:** passwords can be written as SHA-512 crypt hashes (`$6$…`, `isPasswordCrypted: true`) so they are not stored in clear text in the ISO. You can also paste an existing crypt(3) hash.
- **Live validation**, following the Veeam documentation:
  - password complexity (15+ characters, upper/lower case, digit, special character, no more than 4 characters of the same class in a row) and different passwords for every account;
  - MFA secret key format, and not allowed together with a temporary password;
  - user roles: Security Officer only if `veeamso` is enabled, Service Account only on the Software Appliance, `vbrRoles` allowed per role;
  - Hardened Repository without Security Officer requires MFA for `veeamadmin` and all Host Administrators;
  - API key value, name, scopes and validity (1–365 days);
  - hostname of 15 characters or fewer for the domain join;
  - MAC addresses, IPv4/IPv6 addresses with prefix, gateways and DNS servers.
- **Profiles:** export the whole form to JSON and import it later, with or without the secrets.

## How to use

### Virtual machine (CIDATA ISO)

1. Create the VM with **UEFI** firmware and **2 CD/DVD drives**. For a static IP, note the MAC address of the network adapter (better if static).
2. Fill in the form and download `seed.iso`.
3. Mount the appliance ISO on the first CD/DVD drive (boot) and `seed.iso` on the second.
4. Power on the VM. The installation starts by itself, with no boot menu and no confirmation before erasing the disks.
5. When finished, unmount both ISOs and delete `seed.iso`.

### Physical server (CIDATA USB drive)

1. Make sure the server boots in **UEFI** mode.
2. Write the appliance ISO to a USB drive with Rufus in **DD Image** mode.
3. Format a second USB drive as **FAT32** with the label `CIDATA` and copy the generated files to its root (no extensions added, UTF-8, LF line endings).
4. Boot from the first drive with both drives attached.
5. When finished, unplug the drives and delete the files from the `CIDATA` drive.

### vSphere guestinfo

1. If you install from the ISO, mount the appliance ISO and `seed.iso`, which then contains only the autoinstall file. The OVA needs no ISO.
2. With the VM powered off, run `guestinfo-powercli.ps1` or `guestinfo-govc.sh`, or add the parameters manually in *Edit Settings → Advanced Parameters*.
3. Power on the VM.
4. When finished, power off the VM and clear the four `guestinfo.*` parameters.

## Security notes

- The answer file contains passwords, MFA secret keys, API keys and possibly the license. The appliance deletes it from the system disk after the initial configuration, but the ISO, the USB drive or the guestinfo parameters still contain it: **remove them after the deployment**.
- Every boot from the installation media with the autoinstall file attached reinstalls the appliance **without confirmation**.
- Use the SHA-512 hash option to avoid clear-text passwords on the media.
- Exported profiles can contain secrets: store them securely, or export them without secrets.

## Known limitations

- The Enterprise Manager parameters are not documented separately by Veeam: only the common sections are generated.
- The built-in `seed.iso` uses ISO 9660 + Joliet without Rock Ridge. If an installer does not read it, use `build-iso.sh` (`xorriso -as mkisofs -volid cidata -joliet -rock`), as in the official documentation.
- The TOTP parameters in the QR code (SHA1, 6 digits, 30 s) are the standard ones. The Veeam documentation does not state them explicitly: check the first sign-in.
- Unofficial tool, not affiliated with Veeam. Test the generated files on a lab VM before production.

## Self-test

Open `index.html?selftest` (or `index.html?selftest-vsphere`): the page appends a report that checks SHA-512 against known vectors, SHA-512 crypt against the reference vector, CRC-32, and the generated files.

## References

- [Installing Veeam Software Appliance in Unattended Mode](https://helpcenter.veeam.com/docs/vbr/userguide/deployment_linux_automated_deployment.html?ver=13)
- [Answer File Parameters – Veeam Software Appliance](https://helpcenter.veeam.com/docs/vbr/userguide/deployment_linux_silent_deploy_answer_file.html?ver=13)
- [Installing Veeam Infrastructure Appliance in Unattended Mode](https://helpcenter.veeam.com/docs/vbr/userguide/linux_infrastructure_appliance_unattended.html?ver=13)
- [Answer File Parameters – Veeam Infrastructure Appliance](https://helpcenter.veeam.com/docs/vbr/userguide/linux_infrastructure_appliance_answer_file.html?ver=13)
- [Veeam Software Appliance v13.2 – Unattended Deployment](https://community.veeam.com/blogs-and-podcasts-57/veeam-software-appliance-v13-2-unattended-deployment-14427) (Veeam Community)

## License

MIT, as the rest of this repository. The page embeds [qrcode-generator](https://github.com/kazuhikoarase/qrcode-generator) 1.4.4 by Kazuhiko Arase, MIT License.
