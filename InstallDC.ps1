$Credential = Get-Credential -Credential Administrator
$PSSession = New-PSSession -ComputerName 192.168.20.3 -Credential $Credential
# Enter-PSSession -session $PSSession

# $adminPassword = Read-Host "Enter DSRM Administrator Password" -AsSecureString
$adminPassword = ConvertTo-SecureString "Password1" -AsPlainText -Force


Invoke-Command -Session $PSSession -ScriptBlock {

    param($adminPassword)

    # Install Active Directory Domain Services
    Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools
    # Install-WindowsFeature AD-Domain-Services -IncludeManagementTools

    # Import AD DS deployment module
    Import-Module ADDSDeployment

    # Define forest configuration
    $forestParams = @{
        CreateDnsDelegation          = $false
        DomainMode                   = "WinThreshold"
        DatabasePath                 = "C:\Windows\NTDS"
        DomainName                   = "dmmicksandmacks.local"
        DomainNetbiosName            = "dmmicksandmacks"
        ForestMode                   = "WinThreshold"
        InstallDns                   = $true
        LogPath                      = "C:\Windows\NTDS"
        NoRebootOnCompletion         = $true
        SysvolPath                   = "C:\Windows\SYSVOL"
        Force                        = $true
        SafeModeAdministratorPassword = $adminPassword
    }

    # Promote server to Domain Controller
    Install-ADDSForest @forestParams

} -ArgumentList $adminPassword

Invoke-Command -Session $PSSession -ScriptBlock {
    Restart-Computer -Force
}



# ---------------------------------------------------------

Install-WindowsFeature AD-Domain-Services -IncludeManagementTools

Import-Module ADDSDeployment

$adminPass = ConvertTo-SecureString "Password1" -AsPlainText -Force
# $adminPass = ConvertTo-SecureString (Get-Credential) -AsPlainText -Force

Install-ADDSForest -CreateDnsDelegation:$false -DomainMode WinThreshold -DatabasePath C:\Windows\NTDS -DomainName "nwk428pss" -DomainNetbiosName "NWK428PSS" -ForestMode WinThreshold -InstallDns:$true -LogPath C:\Windows\NTDS -NoRebootOnCompletion:$false -SysvolPath C:\Windows\SYSVOL -Force:$true -SafeModeAdministratorPassword $adminPass

# ------------------------------------------------------------------------------------------------------------------
# ------------------------------------------------------------------------------------------------------------------

# $adminPass = Read-Host "Enter DSRM Administrator Password" -AsSecureString
$adminPass = ConvertTo-SecureString "Password1" -AsPlainText -Force

$forestParams = @{
    CreateDnsDelegation = $false
    DomainMode          = "WinThreshold"
    DatabasePath        = "C:\Windows\NTDS"
    DomainName           = "nwk428pss"
    DomainNetbiosName    = "NWK428PSS"
    ForestMode           = "WinThreshold"
    InstallDns           = $true
    LogPath              = "C:\Windows\NTDS"
    NoRebootOnCompletion = $false
    SysvolPath           = "C:\Windows\SYSVOL"
    Force                = $true
    SafeModeAdministratorPassword = $adminPass
}

Install-WindowsFeature AD-Domain-Services -IncludeManagementTools

Import-Module ADDSDeployment

$adminPass = ConvertTo-SecureString "Password1" -AsPlainText -Force
# $adminPass = ConvertTo-SecureString (Get-Credential) -AsPlainText -Force

#  Then. Call the function
Install-ADDSForest @ForestParameters

# Function version
function Install-NewADForest {
    param (
        [hashtable]$ForestParameters
    )

    Install-ADDSForest @ForestParameters
}