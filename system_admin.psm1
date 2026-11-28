
# Function 1 - Record Server logs
function Write-ServerLog {
    param (
        [Parameter(Mandatory)]
        [string]$Message
    )
    $LogFile = "C:\Logs\ServerActivityLog.txt"
    # Get the current date and time.
    $DateTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    # Create the log entry.
    $LogEntry = "$DateTime - `"$Message`""
    # Write the entry to the log file.
    Add-Content -Path $LogFile -Value $LogEntry
}

# Function 2 - Promote Domian controller 
# dmmicksandmacks.local
# 



$Credential = Get-Credential -Credential Administrator
$PSSession = New-PSSession -ComputerName 192.168.20.3 -Credential $Credential
# Enter-PSSession -session $PSSession
# $adminPassword = Read-Host "Enter DSRM Administrator Password" -AsSecureString
$AdminPassword = ConvertTo-SecureString "Password1" -AsPlainText -Force

Invoke-Command -Session $PSSession -ScriptBlock {
    param(
        $AdminPassword
    )
    # Install Active Directory Domain Services
    Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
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
# -----------------------------------------------------
    # Forest added, Now add DNS    
    Get-NetIPAddress
    Set-DnsClientServerAddress -InterfaceAlias Ethernet0 -ServerAddresses 192.168.20.3
<#
# Thsi could be used to set the IP address of the server    
    New-NetIPAddress `
        -InterfaceAlias "Ethernet0" `
        -IPAddress 192.168.20.3 `
        -PrefixLength 24 `
        -DefaultGateway 192.168.20.2
#>
    get-service DNS | Select-Object name,displayname,status
    set-service -Name DNS -StartupType Automatic
<#
# This is a Check that could be used after this is created
    Get-DnsServerZone | Where-Object {
        $_.Zonename -notlike "*.arpa"
    }
#>
    Add-DnsServerPrimaryZone `
        -NetworkId "192.168.20.0/24" `
        -ReplicationScope Domain `
        -DynamicUpdate Secure
<#
# This is a Check that could be used after this is created
    Get-DnsServerZone | Where-Object {
        $_.Zonename -like "*168.192.in-addr.arpa"
    }
#>
    Add-DnsServerResourceRecordPtr `
    -ZoneName "20.168.192.in-addr.arpa" `
    -Name "3" `
    -PtrDomainName "Server1.dmmicksandmacks.local"
# This is a Check that could be used after this is created
#    Get-DnsServerResourceRecord -ZoneName "20.168.192.in-addr.arpa"
} -ArgumentList $adminPassword

# Now restart the Server
Invoke-Command -Session $PSSession -ScriptBlock {
    Restart-Computer -Force
}
# Remove the old PowerShell session
Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue
# Wait for the server to come back online
Write-Host "Waiting for server to restart..." -ForegroundColor Yellow
$ServerIP = "192.168.20.3"
$Timeout = 300 # 5 minutes
$Timer = [System.Diagnostics.Stopwatch]::StartNew()
do {
    Start-Sleep -Seconds 20
    $ServerOnline = Test-Connection -ComputerName $ServerIP -Count 1 -Quiet -ErrorAction SilentlyContinue
    if ($ServerOnline) {
        Write-Host "Server is responding to ping!" -ForegroundColor Green
        break
    }
    Write-Host "Server is still restarting..." -ForegroundColor Yellow
} while ($Timer.Elapsed.TotalSeconds -lt $Timeout)
$Timer.Stop()
if (-not $ServerOnline) {
    Write-Host "Server did not respond within 5 minutes." -ForegroundColor Red
    return
}

<#
#  Then. Call the function
Install-ADDSForest @ForestParameters

# Function version
function Install-NewADForest {
    param (
        [hashtable]$ForestParameters
    )

    Install-ADDSForest @ForestParameters
}
Install-ADDSForest -CreateDnsDelegation:$false -DomainMode WinThreshold -DatabasePath C:\Windows\NTDS -DomainName "nwk428pss" -DomainNetbiosName "NWK428PSS" -ForestMode WinThreshold -InstallDns:$true -LogPath C:\Windows\NTDS -NoRebootOnCompletion:$false -SysvolPath C:\Windows\SYSVOL -Force:$true -SafeModeAdministratorPassword $adminPass
#>
# ---------------------------------------------------------

# Function to establish a PowerShell remote session 
# Function check for device joined to domain and is added to domain in ADUC
function Enter-RemoteConnection {
    param(
        [string]$TargetIPAddress
    )
    # Required Checks - Check whether the client computer is domain-joined and in DC
    # variable used to check CimInstance at required Class Name
    $ComputerInfo = Get-CimInstance -ClassName Win32_ComputerSystem
    $ComputerName = $ComputerInfo.Name
    $ComputerDomainJoined = $ComputerInfo.PartOfDomain
#    $ComputerName = $env:COMPUTERNAME
    $DCIPAddress = "192.168.20.3"
    # Request credentials
    $Credential = Get-Credential -Credential Administrator

#    Check if device is connected to the domain
#    if (-not $ComputerInfo.PartOfDomain) {
    if (-not $ComputerDomainJoined) {
        Write-Host "Computer is not joined to a domain. Cannot establish remote connection." -ForegroundColor Red
        return
    }
    # The If (-not) passed so this is domain joined - Continue
    Write-Host "Client computer is joined to: $($ComputerInfo.Domain)" -ForegroundColor Green

    # Connect to Domain Controller and check Active Directory
    # The prameter that is passed to this is "$ComputerName = $ComputerInfo.Name"
    try {
        $DCSession = New-PSSession `
            -ComputerName $DCIPAddress `
            -Credential $Credential `
            -ErrorAction Stop
        $ADComputer = Invoke-Command -Session $DCSession -ScriptBlock {
            param($ClientName)
# Is this required?
#            Import-Module ActiveDirectory -ErrorAction Stop
            Get-ADComputer -Identity $ClientName -ErrorAction SilentlyContinue
        } -ArgumentList $ComputerName -ErrorAction Stop

        if ($ADComputer) {
            Write-Host "Computer $ComputerName exists in Active Directory." -ForegroundColor Green
        }
        else {
            Write-Host "Computer $ComputerName was not found in Active Directory." -ForegroundColor Red
            Remove-PSSession -Session $DCSession
            return
        }
        # Close Domain Controller session
        Remove-PSSession -Session $DCSession
    }
    catch {
        Write-Host "Error checking Active Directory: $($_.Exception.Message)" -ForegroundColor Red
        if ($DCSession) {
            # IF there is an error, remove the session
            Remove-PSSession -Session $DCSession
        }
        return
    }
    # Active Directory check passed - establish target connection
    try {
        $PSSession = New-PSSession `
            -ComputerName $TargetIPAddress `
            -Credential $Credential `
            -ErrorAction Stop
        Write-Host "Remote PowerShell session established successfully." -ForegroundColor Green
        return $PSSession
    }
    catch {
        Write-Host "Error trying to connect to remote computer: $($_.Exception.Message)" -ForegroundColor Red
    }
    # Do we need to now actuall enter the session???
    # Enter-PSSession -session $PSSession
   
    <#
    OR will the code use this?
    $PSSession = Enter-RemoteConnection -TargetIPAddress "192.168.20.3"
    Enter-PSSession -Session $PSSession
    #>
}


Export-ModuleMember -Function @(
    'Write-ServerLog', 
    'Get-OperatingSystemInfo',
    'Enter-RemoteConnection',
    'Get-XXX',
    'Get-XXX',
    'Get-XXX',
    'Get-XXX',
    'Get-XXX',
    'Get-XXX',
)
