#requires -Version 7.4
[CmdletBinding(DefaultParameterSetName='Offline')]
param(
    [Parameter(ParameterSetName='Offline')]
    [string]$Sample = "$PSScriptRoot/samples/sample-tenant-data.json",
    [Parameter(Mandatory, ParameterSetName='Live')]
    [string]$Tenant,
    [ValidateRange(1,3650)][int]$Days = 90
)
$ErrorActionPreference = 'Stop'

function Get-GraphRows([string]$Uri) {
    while ($Uri) {
        $page = Invoke-MgGraphRequest -Method GET -Uri $Uri -OutputType PSObject
        $page.value
        $Uri = $page.'@odata.nextLink'
    }
}

$registration = @{}
if ($PSCmdlet.ParameterSetName -eq 'Live') {
    Import-Module Microsoft.Graph.Authentication -MinimumVersion 2.0 -MaximumVersion 2.999.999
    Connect-MgGraph -TenantId $Tenant -ContextScope Process -NoWelcome -Scopes User.Read.All,AuditLog.Read.All
    try {
        foreach ($row in (Get-GraphRows '/v1.0/reports/authenticationMethods/userRegistrationDetails')) {
            $registration[$row.id] = $row.isMfaRegistered
        }
        $users = Get-GraphRows '/v1.0/users?$select=id,userPrincipalName,userType,accountEnabled,signInActivity,assignedLicenses&$top=500'
        $now = [datetimeoffset]::UtcNow
    } finally {
        Disconnect-MgGraph | Out-Null
    }
} else {
    $data = Get-Content -LiteralPath $Sample -Raw | ConvertFrom-Json
    $now = [datetimeoffset]$data.asOf
    $users = $data.users
    foreach ($row in $data.registrations) { $registration[$row.id] = $row.isMfaRegistered }
}

foreach ($user in $users) {
    if ($user.userType -ne 'Member') { continue }
    $issues = @()
    if ($user.accountEnabled) {
        $mfa = $registration[$user.id]
        if ($null -eq $mfa) { $issues += 'MFA unknown' }
        elseif (!$mfa) { $issues += 'MFA unregistered' }
    }
    $last = $user.signInActivity.lastSuccessfulSignInDateTime
    $licenses = $user.assignedLicenses.Count
    if (!$last) { $issues += 'Activity unknown' }
    elseif ([datetimeoffset]$last -le $now.AddDays(-$Days)) {
        $issues += "Inactive $Days+ days"
        if ($licenses) { $issues += 'Review licenses' }
    }
    if ($issues.Count) {
        [pscustomobject]@{
            Account = $user.userPrincipalName
            Enabled = $user.accountEnabled
            Licenses = $licenses
            Findings = $issues -join ' | '
        }
    }
}
