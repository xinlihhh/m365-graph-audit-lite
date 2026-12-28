# Microsoft 365 Graph Audit Lite

Find Microsoft 365 members with missing MFA registration, dormant accounts and potentially idle licenses. One read-only PowerShell script uses Microsoft Graph PowerShell SDK v2 for live audits. Try it offline with five fictional accounts first.

## Lite vs Pro

| What you need | Lite (MIT, free) | Pro ($49 once) |
| --- | --- | --- |
| Tenant review | MFA registration, last successful sign-in and assigned license counts | 18 scripts across tenant audits and user lifecycle management |
| Joiners and leavers | Read-only findings | Automated onboarding and offboarding workflows |
| Client handoff | PowerShell objects and CSV export | Client-ready HTML security audit report and MSP runbook |

**Get the M365 Graph MSP Suite** on [Gumroad ($49)](https://vendpluge.gumroad.com/l/m365-graph-msp-suite) or [Whop ($49)](https://whop.com/freelancer-os-2261/m365-graph-v2-msp-lifecycle-tenant-security-audit-suite/). One-time purchase. Pro includes manual review steps for legacy app passwords.

## Quick start offline

From the repository root, run PowerShell 7.4 or later. The sample needs no modules, tenant login or network access.

```sh
pwsh -NoProfile -File ./Get-M365Audit.ps1
```

For reproducible CSV output, run this in PowerShell.

```powershell
./Get-M365Audit.ps1 | ConvertTo-Csv -NoTypeInformation
```

```csv
"Account","Enabled","Licenses","Findings"
"alex@example.invalid","True","1","MFA unregistered"
"blair@example.invalid","True","2","Inactive 90+ days | Review licenses"
"casey@example.invalid","False","0","Inactive 90+ days"
"devon@example.invalid","True","1","MFA unknown | Activity unknown"
```

The [fixture](samples/sample-tenant-data.json) fixes the clock at July 1, 2026 UTC. Blair's last successful sign-in was exactly 90 days earlier. Try `./Get-M365Audit.ps1 -Days 91` and Blair drops off the list. Ellis has no findings.

## Audit a live tenant

Use a fresh PowerShell session. Install the authentication module once, then replace the example domain with your tenant domain.

```powershell
Install-Module Microsoft.Graph.Authentication -Scope CurrentUser -MinimumVersion 2.0.0 -MaximumVersion 2.999.999
./Get-M365Audit.ps1 -Tenant contoso.onmicrosoft.com -Days 90 |
    Export-Csv ./audit.csv -NoTypeInformation
```

Sign in with delegated `User.Read.All` and `AuditLog.Read.All` consent and access to authentication reports and sign-in activity. Reporting may require premium licensing. The script reads paged Graph v1.0 user and registration records with GET and disconnects after the query. Keep account exports private. Only the offline path has been tested here.

## Interpret the findings

- **MFA unregistered** means the registration report returned false for an enabled member. **MFA unknown** means the report lacked an answer. Registration alone cannot establish enforcement.
- **Inactive** includes enabled and disabled members whose last successful sign-in is at least the threshold age. Guests are excluded. Missing timestamps produce **Activity unknown** and never trigger an idle license finding.
- **Review licenses** counts assigned license SKUs on inactive accounts. Check leave, service use and ownership before reclaiming a seat. The script makes no changes to users or licenses.

[MIT license](LICENSE) covers the files in this repository.
