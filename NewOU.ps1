
# Function to copy the System Admin module to the server, from a client - Does exist
function Install-SystemAdminModule {
    param(
        [Parameter(Mandatory)]
        [System.Management.Automation.Runspaces.PSSession]$PSSession
    )
}

# Generic function to test If OU exists
<#
function Test-ADOU {
    param(
        [Parameter(Mandatory)]
        [string]$OUName
    )
    $DomainDisName = (Get-ADDomain).DistinguishedName
    $ExistingOU = Get-ADOrganizationalUnit `
        -SearchBase $DomainDisName `
        -SearchScope OneLevel `
        -Filter * |
        Where-Object { $_.Name -eq $OUName }
    return [bool]$ExistingOU
}
#>
function Test-ADOU { 
    param(
        [string] $ouname
    )
return ([bool] (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq 'OU=$($ouname), $((Get-ADDomain).distinguishedName)'"))
}
# Generic function to create a new OU if needed
function New-ADOU {
    param(
        [Parameter(Mandatory)]
        [string]$NewOUName,
        [string]$NewDescription
    )
    if (-not (Test-ADOU -OUName $NewOUName)) {
        $DomainDisName = (Get-ADDomain).DistinguishedName
        New-ADOrganizationalUnit `
            -Name $NewOUName `
            -Path $DomainDisName `
            -Description $NewDescription `
            -ProtectedFromAccidentalDeletion $true `
            -ErrorAction Stop
        Write-Host "Organisational Unit '$NewOUName' successfully created." `
            -ForegroundColor Green
    }
    else {
        Write-Host "Organisational Unit '$NewOUName' already exists." `
            -ForegroundColor Yellow
    }
}
# Import CSV file containing new OU details - to hastable and the test/Create OU's
# -----------------------------------------
# Fuction uses CSV to Test/Create OU's
function Import-ADOUFromCSV {
        param(
        [string]$CSVPath = "C:\adusers.csv"
    )
    Import-Module "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" -Force
     # Import CSV file containing new OU details
    $AllOUsToBeAdded = @(
                        Import-Csv -LiteralPath $CSVPath -ErrorAction Stop
                    )
    # $AllOUsToBeAdded = Import-Csv -LiteralPath $CSVPath -ErrorAction Stop
    $Credential = Get-Credential -Credential Administrator
    $PSSession = New-PSSession -ComputerName 192.168.20.3 -Credential $Credential

    Install-SystemAdminModule -PSSession $PSSession

    Invoke-Command -Session $PSSession `
        -ArgumentList (,$AllOUsToBeAdded) `
        -ScriptBlock {
        param($AllOUsToBeAdded)
        # Import required modules
        # -----------------------------------------
        Import-Module ActiveDirectory
        Import-Module "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" -Force

    # Create new Organisational Units
    # -------------------------------------------
        foreach ($ADOU in $AllOUsToBeAdded) {
            New-ADOU `
                -NewOUName $ADOU.OU `
                -NewDescription $ADOU.Description
        }
    }
}

function Import-ADOUFromCSV {
    param(
        [string]$CSVPath = "C:\adusers.csv"
    )
    # Import CSV file containing new OU details
    # -----------------------------------------
    $allOUToBeAdded = @(
                        Import-Csv -LiteralPath $CSVPath -ErrorAction Stop
                    )
    # $AllOUsToBeAdded = Import-Csv -LiteralPath $CSVPath -ErrorAction Stop
    # Create new Organisational Units
    # -----------------------------------------
    foreach ($ADOU in $AllOUsToBeAdded) {
        New-ADOU `
            -NewOUName $ADOU.OU `
            -NewDescription $ADOU.Description
    }
}
# -----------------------------------------


<#
Invoke-Command -Session $PSSession -ScriptBlock {
    Import-Module ActiveDirectory
    Import-Module "C:\Powershell\PS_Modules\AD_Management.psm1" -Force
}
Invoke-Command -Session $PSSession `
    -ArgumentList (,$AllOUsToBeAdded) `
    -ScriptBlock {
    param($AllOUsToBeAdded)
    foreach ($ADOU in $AllOUsToBeAdded) {
        New-ADOU `
            -NewOUName $ADOU.OU `
            -NewDescription $ADOU.Description
    }
}
#>

<#
# -----------------------------------------
$AllOUsToBeAdded = Import-Csv -LiteralPath `
    "C:\Users\Administrator\Documents\supportingDocuments\adusers.csv"
# -----------------------------------------

# Create new Organisational Units
# -----------------------------------------
foreach ($ADOU in $AllOUsToBeAdded) {

    New-ADOU `
        -NewOUName $ADOU.OU `
        -NewDescription $ADOU.Description

}
# -----------------------------------------
#>


function Test-ADOU { 
    param(
        [string] $ouname
    )
return ([bool] (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq 'OU=$($ouname), $((Get-ADDomain).distinguishedName)'"))
}

function New-ADOU {
    param (
        [string] $newOUName,
        [string] $newDescription
    )
    if ( -not (Test-ADOU -ouname $newOUName)) {
         New-ADOrganizationalUnit
            -Name $newOUName 
            -Path (Get-ADDomain).distinguishedName
            -Description $newDescription
            -ProtectedFromAccidentalDeletion $true
    }
}

# ---------------------------------------------------------------------------

$allOUToBeAdded = @(
                        Import-Csv -LiteralPath C:\Users\Administrator\Documents\supportingDocuments\adusers.csv
                    )


foreach($adou in $allOUToBeAdded){
    
    create-adou -newADOUName $adou.OU -newADOUDescription $adou.Description

}

# -------------------------------------------------------------------------------