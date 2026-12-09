# Active Directory Home Lab on AWS

A hands-on Windows Server lab I built from scratch on AWS EC2: a new Active Directory domain, 150 users created with PowerShell, a domain-joined machine, Group Policy security controls, and a DHCP server.

I spent nine years in education-sector IT administering Active Directory, Group Policy, and endpoints in an existing environment. This lab was about the other side: **building** the domain myself, from an empty server.

## Architecture

| Server | Role | Details |
|---|---|---|
| **DC01** | Domain controller, DNS, DHCP | Windows Server 2025, EC2 t3.small, private IP 172.31.12.167 |
| **CLIENT01** | Domain member (stands in for a workstation) | Windows Server 2025, EC2 t3.small |

- **Domain:** `lab.local` (NetBIOS `LAB`)
- **Network security:** one security group allows RDP only from my own IP, plus all traffic *between* the two lab servers (for DNS, Kerberos, and LDAP). Nothing else is open.
- **Region:** us-east-2. For a real Canadian organization with residency requirements I would use ca-central-1.

## What I built

### 1. Domain controller
- Renamed the server, installed AD DS, and promoted it to a new forest with integrated DNS, all in PowerShell:
```powershell
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
Install-ADDSForest -DomainName "lab.local" -DomainNetbiosName "LAB" -InstallDns
```

### 2. OUs and 150 users with PowerShell
- [`New-LabUsers.ps1`](New-LabUsers.ps1) creates a `LabUsers` OU with five department OUs (IT, HR, Finance, Sales, Operations) and 30 users in each, with unique usernames, department attributes, and a forced password change at first login.
- Verified: 150 users, 30 per department.

### 3. Domain join and domain login
- Pointed CLIENT01's DNS at the domain controller, confirmed it could resolve `lab.local`, then renamed and joined it in one command:
```powershell
Set-DnsClientServerAddress -InterfaceAlias "Ethernet*" -ServerAddresses "172.31.12.167"
Add-Computer -DomainName lab.local -NewName CLIENT01 -Credential LAB\Administrator -Restart
```
- Granted a standard domain user remote access and signed in as that user (`whoami` → `lab\quinn.lee1`).

### 4. Security policies
- **Account lockout:** 5 failed attempts locks an account for 15 minutes (domain password policy).
- **GPO "IT Users - Security Policy"**, linked to the IT OU:
  - Prohibits access to Control Panel and PC settings
  - Locks the screen after 10 idle minutes and requires a password to unlock
- Tested as a domain user on CLIENT01: Control Panel is blocked with a "restrictions in effect" message.

### 5. DHCP
- Installed the DHCP role, authorized it in Active Directory, and created a scope (10.10.10.100–200) with options for the DNS server (DC01) and DNS domain (`lab.local`).

## Screenshots

| | |
|---|---|
| **Domain created** ![](screenshots/01-domain-created.png) | **Server Manager roles** ![](screenshots/02-server-manager.png) |
| **User-creation script** ![](screenshots/03-user-script.png) | **150 users created** ![](screenshots/04-150-users.png) |
| **30 users per department** ![](screenshots/05-users-per-ou.png) | **IT OU in ADUC** ![](screenshots/06-aduc-it-ou.png) |
| **CLIENT01 joined to lab.local** ![](screenshots/07-client-joined.png) | **Domain user login** ![](screenshots/08-domain-user-login.png) |
| **Account lockout policy** ![](screenshots/09-lockout-policy.png) | **GPO linked to IT OU** ![](screenshots/10-gpo-settings.png) |
| **GPO enforced (Control Panel blocked)** ![](screenshots/11-gpo-enforced.png) | **DHCP scope and options** ![](screenshots/12-dhcp-scope.png) |

## Honest notes on the lab
- **No Windows 10/11 image is available on EC2**, so a second Windows Server stands in for the workstation. The domain join and Group Policy steps are the same.
- **AWS provides DHCP and routing inside the VPC**, so my DHCP scope is configured but left inactive, and I set the client's DNS manually instead. In an on-premises network, this scope would hand clients their DNS settings automatically.
- **Remote Access / NAT** wasn't built here, because routing in an AWS VPC is handled by AWS itself.

## What I learned

**Active Directory and troubleshooting**
- Active Directory depends on DNS: a machine that can't resolve the domain can't join it.
- *Finding* the domain (DNS) and *being trusted* by it (credentials, computer account, Kerberos) are separate problems with similar symptoms.
- Forced password changes and Remote Desktop don't mix: new users set to "change password at next logon" can't sign in over RDP, so I cleared that flag for the test account.
- When one tool fails, try another: `Add-LocalGroupMember` couldn't resolve a new domain account, but the older `net localgroup` command worked straight away.
- Long commands can break when pasted into a remote session; storing long values in variables kept scripts readable and reliable.
- Cleaned up a duplicate, empty GPO created by a typo, a small example of the "GPO sprawl" real environments accumulate.

**Cloud and security**
- Right-sizing matters: the domain controller launched as a t3.micro (1 GB), too small for AD, so I resized it to a t3.small. It's the cost-versus-performance trade-off in every cloud deployment.
- Least privilege at the network layer: RDP is open only to my own IP, and a self-referencing security group rule allows lab-internal traffic without exposing anything to the internet.
- DHCP authorization prevents rogue DHCP servers from handing out bad network settings.
- By default, any domain user can join up to 10 computers to the domain (MachineAccountQuota). Many organizations restrict this to IT staff.

## Tools
Windows Server 2025 · Active Directory Domain Services · DNS · DHCP · Group Policy · PowerShell · AWS EC2 · Security Groups · Remote Desktop

