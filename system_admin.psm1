
# Function 1 - Record Server logs
function Write-ServerLog {
    param (
        [Parameter(Mandatory)]
        [string]$Message
    )

    $LogFile = "C:\MyLogs\ServerActivityLog.txt"

    # Get the current date and time.
    $DateTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

    # Create the log entry.
    $LogEntry = "$DateTime - `"$Message`""

    # Write the entry to the log file.
    Add-Content -Path $LogFile -Value $LogEntry
}


# Function 2 - Promote Domian controller 
# dmmicksandmacks.local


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


Install-ADDSForest @ForestParameters

# Function version
function Install-NewADForest {
    param (
        [hashtable]$ForestParameters
    )

    Install-ADDSForest @ForestParameters
}

# Install-ADDSForest -CreateDnsDelegation:$false -DomainMode WinThreshold -DatabasePath C:\Windows\NTDS -DomainName "nwk428pss" -DomainNetbiosName "NWK428PSS" -ForestMode WinThreshold -InstallDns:$true -LogPath C:\Windows\NTDS -NoRebootOnCompletion:$false -SysvolPath C:\Windows\SYSVOL -Force:$true -SafeModeAdministratorPassword $adminPass




# ---------------------------------------------------------


#  Then. Call the function
Install-ADDSForest @ForestParameters

# Function version
function Install-NewADForest {
    param (
        [hashtable]$ForestParameters
    )

    Install-ADDSForest @ForestParameters
}


