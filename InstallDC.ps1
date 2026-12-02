# Function 2 Part 1 - Promote Domian controller 
# dmmicksandmacks.local
function New-DomainController {
    # Variables for Server configuration
    $ServerIP = "10.1.1.3"
    $InterfaceAlias = "Ethernet0"
    $DomainName = "dmmicksandmacks.local"
    $NetBIOSName = "dmmicksandmacks"
    $NetworkID = "10.1.1.0/24"
    
    # Get server Administrator credentials
    $Credential = Get-Credential -Credential Administrator
    # Get DSRM password securely
    $AdminPassword = Read-Host "Enter Directory Services Restore Mode Administrator Password: " -AsSecureString
    
    # Create PowerShell session - With Try Catch
    try {
        $PSSession = New-PSSession `
            -ComputerName $ServerIP `
            -Credential $Credential `
            -ErrorAction Stop
        Write-Host "Connected to server successfully" -ForegroundColor Green
    }
    catch {
        Write-Host "Unable to connect to server: $_" -ForegroundColor Red
        return
    }
    # Configure Domain Controller and DNS remotely
    try {
        Invoke-Command -Session $PSSession -ScriptBlock {
            param(
                $AdminPassword,
                $ServerIP,
                $InterfaceAlias,
                $DomainName,
                $NetBIOSName,
                $NetworkID
            )
            # Install Active Directory Domain Services
            Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
            # Import AD DS deployment module
            Import-Module ADDSDeployment

            # Define forest configuration
            # -----------------------------------------
            $forestParams = @{
                CreateDnsDelegation           = $false
                DomainMode                    = "WinThreshold"
                DatabasePath                  = "C:\Windows\NTDS"
                DomainName                    = $DomainName
                DomainNetbiosName             = $NetBIOSName
                ForestMode                    = "WinThreshold"
                InstallDns                    = $true
                LogPath                       = "C:\Windows\NTDS"
                NoRebootOnCompletion          = $true
                SysvolPath                    = "C:\Windows\SYSVOL"
                Force                         = $true
                SafeModeAdministratorPassword = $AdminPassword
            }

            # Promote server to Domain Controller
            # -----------------------------------------
            Install-ADDSForest @forestParams
            # -----------------------------------------
            # Forest added, Now restart to run DNS set up after

        } -ArgumentList $AdminPassword, $ServerIP, $InterfaceAlias, $DomainName, $NetBIOSName, $NetworkID

        Write-Host "Domain Controller promotion completed" -ForegroundColor Green
    }
    catch {
        Write-Host "Domain Controller configuration failed: $_" -ForegroundColor Red
        Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue
        return
    }

    # Resstart the server, then server to come back online
    # -----------------------------------------
    Write-Host "Restarting server, waiting for restart..." -ForegroundColor Yellow
    try {
        Invoke-Command -Session $PSSession -ScriptBlock {
            Restart-Computer -Force
        } -ErrorAction Stop
    }
    catch {
        # The connection may close because the server is restarting
        Write-Host "Server restart initiated." -ForegroundColor Yellow
    }
    # -----------------------------------------
    # Remove the old PowerShell session
    Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue

    # Wait for the server to come back online
    # -----------------------------------------    
    # Loop to ping every "x" seconds (start-sleep currently set to 20)
    # $ServerIP = "10.1.1.3" # Already defined at the start of the function
    $Timeout = 300 # 5 minutes
    $Timer = [System.Diagnostics.Stopwatch]::StartNew()
    do {
        Start-Sleep -Seconds 20
        # $ServerOnline = Test-Connection -ComputerName $ServerIP -Count 1 -Quiet -ErrorAction SilentlyContinue
        $ServerOnline = Test-Connection `
            -ComputerName $ServerIP `
            -Count 1 `
            -Quiet `
            -ErrorAction SilentlyContinue
        if ($ServerOnline) {
            Write-Host "Server is responding, restart has completed!" -ForegroundColor Green
            break
        }
        Write-Host "Server is still restarting..." -ForegroundColor Yellow
    } while ($Timer.Elapsed.TotalSeconds -lt $Timeout)
    $Timer.Stop()
    if (-not $ServerOnline) {
        Write-Host "Server did not respond within 5 minutes." -ForegroundColor Red
        return
    }
# END - of function 
}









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


# -----------------------------------------------------# -----------------------------------------------------
# -----------------------------------------------------# -----------------------------------------------------


function Install-DomainController {
    # Variables for Server configuration
    $ServerIP = "192.168.20.3"
    $InterfaceAlias = "Ethernet0"
    $DomainName = "dmmicksandmacks.local"
    $NetBIOSName = "dmmicksandmacks"
    $NetworkID = "192.168.20.0/24"
    
    # Get server Administrator credentials
    $Credential = Get-Credential -Credential Administrator
    # Get DSRM password securely
    $AdminPassword = ConvertTo-SecureString "Password1" -AsPlainText -Force
    # $AdminPassword = Read-Host "Enter DSRM Administrator Password: " -AsSecureString
    
    # Create PowerShell session - With Try Catch
    try {
        $PSSession = New-PSSession `
            -ComputerName $ServerIP `
            -Credential $Credential `
            -ErrorAction Stop
        Write-Host "Connected to server successfully" -ForegroundColor Green
    }
    catch {
        Write-Host "Unable to connect to server: $_" -ForegroundColor Red
        return
    }
    # Configure Domain Controller and DNS remotely
    try {
        Invoke-Command -Session $PSSession -ScriptBlock {
            param(
                $AdminPassword,
                $ServerIP,
                $InterfaceAlias,
                $DomainName,
                $NetBIOSName,
                $NetworkID
            )
            # Install Active Directory Domain Services
            Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
            # Import AD DS deployment module
            Import-Module ADDSDeployment

            # Define forest configuration
            # -----------------------------------------
            $forestParams = @{
                CreateDnsDelegation           = $false
                DomainMode                    = "WinThreshold"
                DatabasePath                  = "C:\Windows\NTDS"
                DomainName                    = $DomainName
                DomainNetbiosName             = $NetBIOSName
                ForestMode                    = "WinThreshold"
                InstallDns                    = $true
                LogPath                       = "C:\Windows\NTDS"
                NoRebootOnCompletion          = $true
                SysvolPath                    = "C:\Windows\SYSVOL"
                Force                         = $true
                SafeModeAdministratorPassword = $AdminPassword
            }

            # Promote server to Domain Controller
            # -----------------------------------------
            Install-ADDSForest @forestParams
            Write-Host "Domain Controller promotion completed" -ForegroundColor Green

            # Forest added, Now add DNS
            # -----------------------------------------
            # Configure DNS client settings
            # -----------------------------------------
            # Set-DnsClientServerAddress -InterfaceAlias Ethernet0 -ServerAddresses 192.168.20.3
            Set-DnsClientServerAddress `
                -InterfaceAlias $InterfaceAlias `
                -ServerAddresses $ServerIP
            # -----------------------------------------
                
            # Configure DNS service
            # -----------------------------------------
            Set-Service -Name DNS -StartupType Automatic
            Start-Service -Name DNS
            # -----------------------------------------

            # Create reverse lookup zone
            # -----------------------------------------
            $ReverseZone = Get-DnsServerZone |
                Where-Object {
                    $_.ZoneName -eq "20.168.192.in-addr.arpa"
                }
            if (-not $ReverseZone) {
                Add-DnsServerPrimaryZone `
                    -NetworkId $NetworkID `
                    -ReplicationScope Domain `
                    -DynamicUpdate Secure
                Write-Host "Reverse lookup zone created" -ForegroundColor Green
            }
            else {
                Write-Host "Reverse lookup zone already exists" -ForegroundColor Yellow
            }
            # -----------------------------------------

            # Create PTR record
            # -----------------------------------------
            $HostName = $env:COMPUTERNAME
            $HostFQDN = "$HostName.$DomainName"
            $LastOctet = $ServerIP.Split(".")[-1]
            $ExistingPTR = Get-DnsServerResourceRecord `
                -ZoneName "20.168.192.in-addr.arpa" `
                -Name $LastOctet `
                -RRType PTR `
                -ErrorAction SilentlyContinue
            if (-not $ExistingPTR) {
                Add-DnsServerResourceRecordPtr `
                    -ZoneName "20.168.192.in-addr.arpa" `
                    -Name $LastOctet `
                    -PtrDomainName $HostFQDN
                Write-Host "PTR record created" -ForegroundColor Green
            }
            else {
                Write-Host "PTR record already exists" -ForegroundColor Yellow
            }
            # -----------------------------------------

            # Display DNS configuration
            # -----------------------------------------
            Get-DnsServerZone |
                Where-Object {
                    $_.ZoneName -notlike "*.arpa"
                }
            # -----------------------------------------
        } -ArgumentList $AdminPassword, $ServerIP, $InterfaceAlias, $DomainName, $NetBIOSName, $NetworkID

    }
    catch {
        Write-Host "Domain Controller configuration failed: $_" -ForegroundColor Red
        Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue
        return
    }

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

    # Restart the server
    # -----------------------------------------
    Write-Host "Restarting Domain Controller..." -ForegroundColor Yellow
    try {
        Invoke-Command -Session $PSSession -ScriptBlock {
            Restart-Computer -Force
        } -ErrorAction Stop
    }
    catch {
        # The connection may close because the server is restarting
        Write-Host "Server restart initiated." -ForegroundColor Yellow
    }
        # Remove old PowerShell session
    Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue
    # -----------------------------------------
}
<#    # -----------------------------------------

    # Wait for PowerShell remoting
    # -----------------------------------------
    Write-Host "Waiting for PowerShell remoting..." -ForegroundColor Yellow
    # Use domain Administrator credentials after promotion
    $DomainCredential = Get-Credential -Credential "$NetBIOSName\Administrator"
    $Timer = [System.Diagnostics.Stopwatch]::StartNew()
    $RemotingOnline = $false
    do {
        Start-Sleep -Seconds 10
        try {
            $PSSession = New-PSSession `
                -ComputerName $ServerIP `
                -Credential $DomainCredential `
                -ErrorAction Stop

            $RemotingOnline = $true
        }
        catch {
            Write-Host "PowerShell remoting is not ready..." -ForegroundColor Yellow
        }
    } while (-not $RemotingOnline -and $Timer.Elapsed.TotalSeconds -lt $Timeout)
    $Timer.Stop()
    if ($RemotingOnline) {
        Write-Host "Domain Controller is back online!" -ForegroundColor Green
        Write-Host "PowerShell remoting is available!" -ForegroundColor Green
        # Test Active Directory and DNS
        Invoke-Command -Session $PSSession -ScriptBlock {
            Write-Host "`nActive Directory Domain:" -ForegroundColor Cyan
            Get-ADDomain | Select-Object DNSRoot, NetBIOSName
            Write-Host "`nDNS Service:" -ForegroundColor Cyan
            Get-Service DNS | Select-Object Name, Status, StartType
            Write-Host "`nDNS Zones:" -ForegroundColor Cyan
            Get-DnsServerZone |
                Select-Object ZoneName, ZoneType, IsDsIntegrated
        }
    }
    else {
        Write-Host "PowerShell remoting did not become available within 10 minutes." -ForegroundColor Red
    }
    # Close final session
    if ($PSSession) {
        Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue
    }
#>

# -----------------------------------------------------# -----------------------------------------------------
# -----------------------------------------------------# -----------------------------------------------------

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
# -----------------------------------------------------
    Install-ADDSForest @forestParams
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
