<# ------------------------------------------------------------
# ICTNWK428 Create scripts for networking - Assessment 2 - Operating System Information Configuration
# File: system_admin.psm1
# Purpose: Complete server tasks
# Author: Daniel McHendrie
# Date: 1/12/2026

# Version 1-10.1.1.0.24
# IPv4: 10.1.1.0/24
-----------------------
### Helpfull commands ###
Use with: Import-Module "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" -Force
Check functiosn and supporting documents
------------------------------------------------------------#>
<# Supporting Documents:
    - adusers.csv
    - ExecuteOnServer.psm1
        [ Import-Module "C:\Powershell\PSModules\ExecuteOnServer\ExecuteOnServer.psm1")" ]
    - 
#>
#------------------------------------------------------------------------------------------
<#  Errrors:
- Currently the DHCP is deploying and working, all check pointing to wards this being 
- Issues with the testing as the VM servers are not using 10.1.1.0/24 
- TS issue - Changing server and client IPv4 addresses to the DHCP network
#>
#------------------------------------------------------------------------------------------
<# Function list:
    - Write-ServerLog
    - Test-ServerLog 
    - Install-DomainController
    - Enter-RemoteConnection
    - New-ADOU
    - New-ADUserAccount
    - New-ADOUFromCSV
    - New-ADUserFromCSV
    - New-ADComputerObjectFromServer
    - New-DhcpService
    - Get-TopTenSystemErrorsRemote
    - New-DiskCleanupTask
    - New-MickAndMacksSDriveGPO

    - Add-SystemAdminModule
#>
#------------------------------------------------------------------------------------------
<# Scrpits and Logs - Files and Folder Paths

    - C:\Powershell\PSModules\SystemAdmin
    - C:\Powershell\PSModules\SystemAdmin\system_admin.psm1
    
    - C:\Powershell\PSModules\ExecuteOnServer
    - C:\Powershell\PSModules\ExecuteOnServer\ExecuteOnServer.psm1
        # This was slightly modified for use in Assessment 2
    
    - C:\Powershell\Logs
    - C:\Powershell\Logs\ServerActivityLog.txt

    - C:\myLogs
    - C:\myLogs\toptenerrors.txt

    - C:\Powershell\CSV
    - C:\Powershell\CSV\adusers.csv

    - C:\Powershell\PSScripts
    - C:\Powershell\PSScripts\Map_SDrive_MickandMacks.ps1
    - \\SERVER1\mickandmacks_share (\\10.1.1.3\mickandmacks_share)
#>

## START ##


# Function to write server logs, invoked from the client and uses and PSSession(for the target server) and the message you need to log
function Write-ServerLog {
    param(
        [Parameter(Mandatory)]
        [System.Management.Automation.Runspaces.PSSession]$PSSession,
        [Parameter(Mandatory)]
        [string]$Message
    )
    # Check folder paths and files then write the log entires to the serve
    # Testing Invoke session with not passing argumnet $Message - try using "$using:Message"
    Invoke-Command -Session $PSSession -ScriptBlock {
        try {
            # Define local log paths
            # Assessmetn requirement did not define a file path - "C:\Powershell\Logs\ServerActivityLog.txt" 
            # -----------------------------------------
            $LogDirectory = "C:\Powershell\Logs"
            $LogsFile = "ServerActivityLog.txt"
            $FullLogsPath = Join-Path $LogDirectory $LogsFile
            # Check whether destination folder exists locally
            # -----------------------------------------
            if (Test-Path -LiteralPath $LogDirectory -PathType Container) {
                Write-Verbose "Logs directory already exists locally."
            }
            else {
                New-Item -Path $LogDirectory -ItemType Directory -Force |
                    Out-Null
                Write-Verbose "Logs directory created locally."
            }
            # -----------------------------------------
            # Get the current date and time.
            $DateTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
            # Create the log entry.
            # Testing to not pass the variable but instead use "$using:Variable"
            $LogEntry = "$DateTime - $using:Message"
            # Write the entry to the log file.
            Add-Content -Path $FullLogsPath -Value $LogEntry
        }
        catch {
            Write-Error "Unable to write server log: $($_.Exception.Message)"
        }
    }
}
# Call with - Execute function using required variables: -PSSession $PSSession -Message
# Write-ServerLog -PSSession $PSSession -Message $Message

#------------------------------------------------------------------------------------------------------------------------------------


# Function - Test function to use "ExecuteOnServer.psm1" and the record this with Function "Write-ServerLog" 
function Test-ServerLog {
    param(
        [Parameter(Mandatory)]
        [string]$ServerIP
    )
    # Import required modules
    Import-Module "C:\Powershell\PSModules\ExecuteOnServer\ExecuteOnServer.psm1" -Force
    Import-Module "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" -Force
 
    # Get the client computer name BEFORE connecting
    $ClientName = (Get-CimInstance -ClassName Win32_ComputerSystem).Name
    try {
        # Connect to the server - This will return a PSSession
        $PSSession = connect-to-computer -ServerIP $ServerIP
        # invoke command to get device name from remote connection device
        $RemoteDeviceName = Invoke-Command -Session $PSSession -ScriptBlock {
            (Get-CimInstance -ClassName Win32_ComputerSystem).Name
        }
        # build the message
        $message = "The Client: $ClientName has connect to the target device: $RemoteDeviceName" 
        write-host $message
        # Use Server log function to record the activity on the server
        Write-ServerLog -PSSession $PSSession -Message $Message -ErrorAction stop
        # Confirmation logs are completed
        Write-Host "Server Logs have been recorded" -ForegroundColor Green
    }
    catch {
        Write-Host "An error occurred: $($_.Exception.Message)" -ForegroundColor Red
    }
    finally {
        # Close the remote session if one was established
        if ($PSSession) {
            Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue
        }
    }
# End - of function 
}
# Call with - Execute function using target Server IP address
# Test-ServerLog -ServerIP "10.1.1.3"


#------------------------------------------------------------------------------------------------------------------------------------
#------------------------------------------------------------------------------------------------------------------------------------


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

# Function 2 Part 2 - Promote Domian controller 
# dmmicksandmacks.local
function Set-DNSConfig {
    # Variables for Server configuration
    $ServerIP = "10.1.1.3"
    $DomainName = "dmmicksandmacks.local"
    $InterfaceAlias = "Ethernet0"
    $NetworkID = "10.1.1.0/24"

    # Get server Administrator credentials
    $Credential = Get-Credential -Credential Administrator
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
                $ServerIP,
                $DomainName,
                $InterfaceAlias,
                $NetworkID
            )
            # Forest added, Now add DNS

            # Configure DNS client settings
            # -----------------------------------------
            # Set-DnsClientServerAddress -InterfaceAlias Ethernet0 -ServerAddresses 10.1.1.3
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
                    $_.ZoneName -eq "1.1.10.in-addr.arpa"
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
                -ZoneName "1.1.10.in-addr.arpa" `
                -Name $LastOctet `
                -RRType PTR `
                -ErrorAction SilentlyContinue
            if (-not $ExistingPTR) {
                Add-DnsServerResourceRecordPtr `
                    -ZoneName "1.1.10.in-addr.arpa" `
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
        } -ArgumentList $ServerIP, $DomainName, $InterfaceAlias, $NetworkID

    }
    catch {
        Write-Host "DNS configuration failed: $_" -ForegroundColor Red
    }
    finally {
        Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue
    }
# END - of function 
}

<#
# Function 2 - Promote Domian controller 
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
            Write-Host "Domain Controller promotion completed" -ForegroundColor Green
            # -----------------------------------------
            # Forest added, Now add DNS


            # Configure DNS client settings
            # -----------------------------------------
            # Set-DnsClientServerAddress -InterfaceAlias Ethernet0 -ServerAddresses 10.1.1.3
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
                    $_.ZoneName -eq "1.1.10.in-addr.arpa"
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
                -ZoneName "1.1.10.in-addr.arpa" `
                -Name $LastOctet `
                -RRType PTR `
                -ErrorAction SilentlyContinue
            if (-not $ExistingPTR) {
                Add-DnsServerResourceRecordPtr `
                    -ZoneName "1.1.10.in-addr.arpa" `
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

    # Wait for the server to come back online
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
#>

#------------------------------------------------------------------------------------------------------------------------------------
#------------------------------------------------------------------------------------------------------------------------------------




# Function to establish a PowerShell remote session 
# Function check for device joined to domain and is added to domain in ADUC

# $PSSession = Enter-RemoteConnection -TargetIPAddress "192.168.20.X"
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
    $DCIPAddress = "10.1.1.3"
    # Request credentials
    $Credential = Get-Credential -Credential Administrator

#    Check if device is connected to the domain
#    if (-not $ComputerInfo.PartOfDomain) {
    if (-not $ComputerDomainJoined) {
        Write-Host "Computer is not joined to a domain. Cannot establish remote connection." -ForegroundColor Red
        return
    }
    # The If (-not) passed so this is domain joined - Continue
    Write-Verbose "Client computer is joined to: $($ComputerInfo.Domain)"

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
        # Import-Module ActiveDirectory -ErrorAction Stop
            Get-ADComputer -Identity $ClientName -ErrorAction SilentlyContinue
        } -ArgumentList $ComputerName -ErrorAction Stop

        if ($ADComputer) {
            Write-Verbose "Computer $ComputerName exists in Active Directory."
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
        Write-Verbose "Error checking Active Directory: $($_.Exception.Message)"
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
        Write-Verbose "Remote PowerShell session established successfully."
        return $PSSession
    }
    catch {
        Write-Host "Error trying to connect to remote computer: $($_.Exception.Message)" -ForegroundColor Red
    }
    # Do we need to now actuall enter the session???
    # Enter-PSSession -session $PSSession
}
# Call with - Execute function using target Server IP address
# Enter-RemoteConnection -TargetIPAddress "10.1.1.3"


# ----------------------------------------------------------
#     Active directory functions - Adding OU's and Users
# ----------------------------------------------------------

# Generic function to test If OU exists
function Test-ADOU {
    param(
        [string]$newOUName
    )
    $DomainDistName = (Get-ADDomain).DistinguishedName
    $OU = Get-ADOrganizationalUnit `
        -Filter "DistinguishedName -eq 'OU=$newOUName,$DomainDistName'"
    return [bool]$OU
}
# ---------------------------------------------------------------------------------

# function Test if AD usser accoutn exist
function Test-ADUser { 
    param(
        [string] $samaccountname
    )
return ([bool] (Get-ADUser -Filter "SamAccountName -eq '$samaccountname'"))
}
# ---------------------------------------------------------------------------------

# Function for get the AD domain Info
function Get-ADDomainInfo{
    param(
    [string] $addomainProperty
    )
    return (Get-ADDomain | Select-Object -Property $addomainProperty)
}
# ---------------------------------------------------------------------------------

# Generic function to create a new OU if needed
function New-ADOU {
    param(
        [Parameter(Mandatory)]
        [string]$newOUName,
        [string]$newOUDescription
    )
    if (-not (Test-ADOU -OUName $newOUName)) {
        $domainDistName = (Get-ADDomain).DistinguishedName
        try {
            New-ADOrganizationalUnit `
                -Name $newOUName `
                -Path $domainDistName `
                -Description $newOUDescription `
                -ProtectedFromAccidentalDeletion $true `
                -ErrorAction Stop
            Write-Host "Organisational Unit $($newOUName) successfully created." `
                -ForegroundColor Green
        }
        catch {
            Write-Host "Unable to create Organisational Unit $($newOUName): $($_.Exception.Message)" `
                -ForegroundColor Red
        }
    }
    else {
        Write-Host "Organisational Unit $NewOUName already exists." `
            -ForegroundColor Yellow
    }
}

# Function to create new AD Users
function New-ADUserAccount{
    param(
    [string] $newADUserFirstname,
    [string] $newADUserLastname,
    [string] $accountOUName,
    [string] $newOUDescription,
    [System.Security.SecureString] $AccountPassword
    )
    # Now password is passwrd to funciton, 1 passwrd that is reused for all accounts.
    # This is no longer a hard coded password, but a single password that is used for all accounts.

    $userfullname = "$($newADUserFirstname) $($newADUserLastname)" 
    $samaccountname = "$($newADUserFirstname).$($newADUserLastname)"

    $domainDNSRoot = Get-ADDomainInfo -addomainProperty "DNSRoot"
    $domainDistName = (Get-ADDomain).DistinguishedName
    $pricipalname = "$($samaccountname)@$($domainDNSRoot.DNSRoot)"

    if (-not (Test-ADOU -NewOUName $accountOUName)) {
        New-ADOU -NewOUName $accountOUName -NewOUDescription $NewOUDescription
    }
    else {
        Write-Host "Organisational Unit $accountOUName already exists." `
            -ForegroundColor Yellow
    }
    if (Test-ADUser -samaccountname $samaccountname) {
            write-host "User account for $userfullname already exists in ADUC" -ForegroundColor Yellow
    }
    else {
        New-ADUser -GivenName $newADUserFirstname `
            -Surname $newADUserLastname `
            -Name $userfullname `
            -DisplayName $userfullname `
            -SamAccountName $samaccountname `
            -UserPrincipalName $pricipalname `
            -AccountPassword $AccountPassword `
            -Path "OU=$accountOUName,$domainDistName" `
            -Enabled $true `
            -ErrorAction Stop

#            -AccountPassword (ConvertTo-SecureString "Password1" -AsPlainText -Force) `

        if (Test-ADUser -samaccountname $samaccountname) {
            write-host "User accounn for $($userfullname) has been created." -ForegroundColor green
        }
    }
}

# Import CSV file containing new OU details - to hastable and the test/Create OU's
# -----------------------------------------
# Fuction uses CSV to Test/Create OU's
function New-ADOUFromCSV {
        param(
        [string]$CSVPath = "C:\Powershell\CSV\adusers.csv"
    )
    Import-Module "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" -Force
     # Import CSV file containing new OU details, store in a hashtable
    $AllOUsToBeAdded = @(
                        Import-Csv -LiteralPath $CSVPath -ErrorAction Stop
                    )
    # $AllOUsToBeAdded = Import-Csv -LiteralPath $CSVPath -ErrorAction Stop
    $Credential = Get-Credential -Credential Administrator
    $PSSession = New-PSSession -ComputerName 10.1.1.3 -Credential $Credential

    # This uses a module function to copy the "system_admin.psm1" to the target, for later use
    Add-SystemAdminModule -PSSession $PSSession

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
                -NewOUDescription $ADOU.Description
        }
    }
}

# Import CSV file containing new AD User details
# -----------------------------------------

# Import CSV file containing new AD User details
# -----------------------------------------
function New-ADUserFromCSV 
{
    param(
        [string]$CSVPath = "C:\Powershell\CSV\adusers.csv"
    )
    # Import CSV file
    $AllADUsersToBeAdded = @(
        Import-Csv -LiteralPath $CSVPath -ErrorAction Stop
    )
    # Establish remote PowerShell session
    $Credential = Get-Credential -Credential Administrator
    $PSSession = New-PSSession `
        -ComputerName 10.1.1.3 `
        -Credential $Credential
    try {
        # Check / Copy SystemAdmin module on/to remote server
        Add-SystemAdminModule -PSSession $PSSession

        # Create AD user accounts on domain controller
        Invoke-Command -Session $PSSession `
            -ArgumentList (,$AllADUsersToBeAdded) `
            -ScriptBlock {
            param($AllADUsersToBeAdded)

            # Get the password that is to be used to create accounts. This is a single password for all accounts
            # the password could update to use a different password for each account, if required.
            $AccountPassword = (ConvertTo-SecureString (Read-Host "Please enter New Account(S) password: ") -AsPlainText -Force)
            # This used to be a hard coded password - This is more secure
            # Had issues with defining this before the invoke and passing thru, it would bind with the hashtable 
            # - Create inside the remote session and then pass to the function that creates the account(s).

            # Import required modules
            Import-Module ActiveDirectory
            Import-Module "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" -Force

            # Create AD user accounts
            foreach ($ADUser in $AllADUsersToBeAdded) {
                New-ADUserAccount `
                    -newADUserFirstname $ADUser.Firstname `
                    -newADUserLastname $ADUser.Surname `
                    -accountOUName $ADUser.OU `
                    -newOUDescription $ADUser.Description `
                    -accountPassword $AccountPassword
            }
        }
    }
    Catch {
        Write-Host "An error occurred with AD Account(S) Creation: $($_.Exception.Message)" -ForegroundColor Red
    }
    # Always remove the PSSession in the finally block to ensure it is closed even if an error occurs
    finally {
        # Always close remote PowerShell session
        if ($PSSession) {
            Remove-PSSession -Session $PSSession
        }
    }
}


#------------------------------------------------------------------------------------------------------------------------------------
#------------------------------------------------------------------------------------------------------------------------------------



<#
## *** This was created but is not require dfor the Assessment!!! *** ###
#-------------------------------------------------------------------------
# Function to create a new computer object in Active Directory
# Running from a client so will invoke the commands
function New-ADComputerObjectFromClient {
    param(
        [System.Management.Automation.Runspaces.PSSession]$PSSession,
        [string]$ComputerName,
        [string]$SamAccountName,
        [string]$ComputerOU = "CN=Computers"
    )
    # Execute commands on the domain controller
    Invoke-Command -Session $PSSession -ScriptBlock {
        param(
            $ComputerName,
            $SamAccountName,
            $ComputerOU
        )
        # Get the domain distinguished name
        $DomainDistinguishedName = (Get-ADDomain).DistinguishedName
        # Build the computer object's distinguished name
        $ComputerPath = "$ComputerOU,$DomainDistinguishedName"
        # Create the computer object
        New-ADComputer `
            -Name $ComputerName `
            -SamAccountName $SamAccountName `
            -Path $ComputerPath
    } -ArgumentList $ComputerName, $SamAccountName, $ComputerOU
}

# This will be called with this and need a PSSession
New-ADComputerObjectFromClientt `
    -PSSession $PSSession `
    -ComputerName "ClientPC01" `
    -SamAccountName "W11Client1"

$PSSession = Enter-RemoteConnection -TargetIPAddress "10.1.1.3"
#>
# Function to create a new computer object in Active Directory
# Running from the server (Domain Controller) and invoking commands on the client

#------------------------------------------------------------------------------------------------------------------------------------
#------------------------------------------------------------------------------------------------------------------------------------

#Function - To Add a target Client to the domain, from the DC Server
function New-ADComputerObjectFromServer {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ClientIPAddress,
        [string]$ComputerOU = "CN=Computers"
        # default OU(CN) for computer location, if not specify an OU when calling
#        [System.Management.Automation.Runspaces.PSSession]$PSSession
#        Changed and no longer using this step to try with passed $PSSession
)
    # Get credentials and create PSSession
    $Credential = Get-Credential -Credential Administrator
    $PSSession = New-PSSession `
        -ComputerName $ClientIPAddress `
        -Credential $Credential `
        -ErrorAction Stop

<# Removed thsi section to just make it a normal get cred and PSSession
    # Establish PSSession to the client
    # -----------------------------------------------------
    # Check whether a valid PSSession was supplied
    if (
        -not $PSSession -or
        $PSSession.State -ne "Opened" -or
        $PSSession.ComputerName -ne $ClientIPAddress
    ) {
        # Search for an existing session to the correct client IP address = $ClientIPAddress
        $PSSession = Get-PSSession | Where-Object {
            $_.ComputerName -eq $ClientIPAddress -and
            $_.State -eq "Opened"
        } | Select-Object -First 1
        # Create a new session if one does not already exist
        if (-not $PSSession) {
            $Credential = Get-Credential -Credential Administrator
            $PSSession = New-PSSession `
                -ComputerName $ClientIPAddress `
                -Credential $Credential `
                -ErrorAction Stop
        }
    }
#>  # -----------------------------------------------------

    # Create computer object in Active Directory (locally, on the server)
    # -----------------------------------------------------
    # Get the domain distinguished name, from the DC server (local)
    $DomainDistinguishedName = (Get-ADDomain).DistinguishedName
    # Build the computer object's distinguished name
    $ComputerPath = "$ComputerOU,$DomainDistinguishedName"

    # Retrieve (PSSession) the computer name from the client, store as a veriable
    $ComputerName = Invoke-Command -Session $PSSession -ScriptBlock {
        (Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop).Name
    }
    # Check that the computer name was successfully retrieved (not null or WhiteSpace)
    if ([string]::IsNullOrWhiteSpace($ComputerName)) {
        Write-Host "Unable to retrieve the client computer name." -ForegroundColor Red
        Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue
        return
    }

    # Create computer object in Active Directory, using verable obtianed above
    New-ADComputer `
        -Name $ComputerName `
        -Path $ComputerPath `
        -ErrorAction Stop
        # -SamAccountName $ComputerName `
    # -----------------------------------------------------

    # Add the device to the Domaim (current DC Server Domain)
    # -----------------------------------------------------        
    # Retrieve domain information (Locally, from server)
    $DomainName = (Get-ADDomain).DNSRoot
    # Workstation (target device) Admin creds
        # $WSCredential = Get-Credential -Credential Administrator
    $DomainCredential = Get-Credential `
        -UserName "$((Get-ADDomain).NetBIOSName)\Administrator" `
        -Message "Please enter teh password for domain admin: $((Get-ADDomain).NetBIOSName)\Administrator"
#        -UserName "$((Get-ADDomain).NetBIOSName)\Administrator"
        # Add the device to the Domain ( Remote PSSession to client)
 
    try {
        # Add the device to the domain (remote PSSession to client)
        Invoke-Command -Session $PSSession -ScriptBlock {
            param(
                [string]$DomainName,
                [System.Management.Automation.PSCredential]$DomainCredential
            )
            Add-Computer `
                -DomainName $DomainName `
                -Credential $DomainCredential `
                -ErrorAction Stop `
                -Restart
        } -ArgumentList $DomainName, $DomainCredential -ErrorAction Stop

        Write-Host "Client Has been added to the domain and is restarting." -ForegroundColor Yellow
    }
    catch {
        Write-Host "Failed to add client to the domain." -ForegroundColor Red
        Write-Host $_.Exception.Message -ForegroundColor Red
        return
    }
    finally {
        # Remove the old PowerShell session
        Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue
    }
    # -----------------------------------------------------

    # Wait for the client to restart and become available
    # Test to confirm the client as retarted
    # -----------------------------------------------------
    $Timeout = 300 # 5 minutes
    $Timer = [System.Diagnostics.Stopwatch]::StartNew()
    $ClientOnline = $false
    do {
        Start-Sleep -Seconds 20
        # Check whether the client is responding to PowerShell Remoting
        try {
            $ClientOnline = Test-WSMan `
                -ComputerName $ClientIPAddress `
                -ErrorAction Stop
            if ($ClientOnline) {
                Write-Host "Client has restarted and WinRM is responding!" -ForegroundColor Green
                break
            }
        }
        catch {
            $ClientOnline = $false
        }
    } while ($Timer.Elapsed.TotalSeconds -lt $Timeout)
    $Timer.Stop()
    # Check whether the client has returned online
    if (-not $ClientOnline) {
        Write-Host "Client did not become available within 5 minutes." -ForegroundColor Red
        return
    }
    # -----------------------------------------------------
# END - of function 
}



# Function - Configure new DHCP services
#------------------------------------------------------------------
function New-DhcpService {
# DHCP network configuration
    $networkIp = "10.1.1.0"
    $startRange = "10.1.1.100"
    $endRange = "10.1.1.200"
    $subnetMask = "255.255.255.0"


    # Sub Function 1 - Retrieve server IP address
    #------------------------------------------------------------------
    function Get-ServerIPAddress {
        $serverIP = Get-NetIPAddress -AddressFamily IPv4 |
            Where-Object {
                $_.InterfaceAlias -notlike "*Loopback*" -and
                $_.IPAddress -notlike "169.254.*"
            } |
            Select-Object -First 1 -ExpandProperty IPAddress
        return $serverIP
    }
    #------------------------------------------------------------------

    # Sub Function 2 - Install DHCP Windows feature
    #------------------------------------------------------------------
    function Get-dhcpWindowsFeature {
        $feature = Get-WindowsFeature -Name DHCP
        if (-not $feature.Installed) {
            Install-WindowsFeature -Name DHCP -IncludeManagementTools -ErrorAction Stop
            Write-Host "DHCP feature installed successfully." -ForegroundColor Green
        }
        else {
            Write-Host "DHCP feature is already installed." -ForegroundColor Yellow
        }
    }
    #------------------------------------------------------------------

    # Sub Function 3 - Authorise DHCP server
    #------------------------------------------------------------------
    function Set-ServerAuthorisation {
        $serverIP = Get-ServerIPAddress
        $serverName = (Get-ADDomain).InfrastructureMaster
        # Server name is the FQDN for the server - Build this from server veriables: 'env:Comp' + "ADDomain.DNSRoot"
        # $serverName = "$($env:COMPUTERNAME).$((Get-ADDomain).DNSRoot)"

    <# # Original script - Now using 'If' to check if this is already authorised
            Add-DhcpServerInDC -dnsname $serverName `
            -IPAddress $serverIP    
        }
    #> 
        # Verable requiered to check if the srever is already authorised 
        $authorisedServers = Get-DhcpServerInDC
        # Run a check to confimr if this is already authorised
        if (-not ($authorisedServers.DnsName -eq $serverName)) {
            Add-DhcpServerInDC `
                -DnsName $serverName `
                -IPAddress $serverIP `
                -ErrorAction Stop
            Write-Host "DHCP server authorised successfully." -ForegroundColor Green
        }
        else {
            Write-Host "DHCP server is already authorised." -ForegroundColor Yellow
        }
    }
    #------------------------------------------------------------------


    # Sub Function 4 - Configure DHCP IP ranges
    #------------------------------------------------------------------
    function Set-ipRangesForClients {
        # Check existing DHCP scopes
        $existingScope = Get-DhcpServerv4Scope `
            -ScopeId $networkIp `
            -ErrorAction SilentlyContinue
        if (-not $existingScope) {
            Add-DhcpServerv4Scope `
                -Name "ClientIPaddresses" `
                -StartRange $startRange `
                -EndRange $endRange `
                -SubnetMask $subnetMask `
                -State Active `
                -ErrorAction Stop
            Write-Host "DHCP IP scope created successfully." -ForegroundColor Green
        }
        else {
            Write-Host "DHCP scope already exists." -ForegroundColor Yellow
        }
    }
    #------------------------------------------------------------------

    # Sub Function 5 - Configure DHCP client options
    #------------------------------------------------------------------
    function Set-dhcpClientOption {
        Set-DhcpServerv4OptionValue `
            -ScopeId $networkIp `
            -DnsServer (Get-ServerIPAddress) `
            -DnsDomain (Get-ADForest).RootDomain `
            -ErrorAction Stop
        Write-Host "DHCP client options configured successfully." -ForegroundColor Green
    }
    #------------------------------------------------------------------

    # Call functions in order
    #------------------------------------------------------------------
    Write-Host "DHCP feature installation."
    Get-dhcpWindowsFeature
    Write-Host "DHCP server authorisation."
    Set-ServerAuthorisation
    Write-Host "Configuring DHCP IP ranges."
    Set-ipRangesForClients
    Write-Host "Configuring DHCP client options."
    Set-dhcpClientOption
    Write-Host "Checking DHCP Server service. `nRestarting DHCP Server service."
    Restart-Service -Name DHCPServer #-verbose
    $service = Get-Service |
        Where-Object { $_.DisplayName -eq "DHCP Server" }
    if ($service.Status -ne "Running") {
        Start-Service -Name $service.Name
    }
    Get-Service -Name DHCPServer
    Write-Host "DHCP configuration completed." -ForegroundColor Green
    #------------------------------------------------------------------

# END of Function 
}
# Call with this - "New-dhcpService"


#------------------------------------------------------------------------------------------------------------------------------------
#------------------------------------------------------------------------------------------------------------------------------------



# Function - Get the to 10 system errors for a remote device usign remote PowerShell session
function Get-TopTenSystemErrorsRemote {
    param(
        [string]$TargetIPAddress = "localhost" # Possibly also use the loopback - IP: 127.0.0.1
    )
    # Initialise PSSession - set to null to help with errors
    $PSSession = $null
<#
    # Validate target is localhost or a valid IPv4 address
    if ($TargetIPAddress -ne "localhost") {
        $IPAddressObject = $null
        if (
            -not [System.Net.IPAddress]::TryParse(
                $TargetIPAddress,
                [ref]$IPAddressObject
            ) -or
            $IPAddressObject.AddressFamily -ne
                [System.Net.Sockets.AddressFamily]::InterNetwork
        ) {
            Write-Host "Invalid target. Please provide a valid IPv4 address or localhost." `
                -ForegroundColor Red
            return
        }
    }
#>
    # This could possibly use the function from module "Enter-RemoteConnection"
    # $PSSession = Enter-RemoteConnection $TargetIPAddress

    # For now configuring to create the PSSession here
    $Credential = Get-Credential -Credential Administrator

    # Try a remote PowerShell session
    try {
        $PSSession = New-PSSession -ComputerName $TargetIPAddress -Credential $Credential -ErrorAction Stop
        # Check to make sure the PSSession was established
        if (-not $PSSession) {
            Write-Host "Unable to establish remote session. Exiting function." `
                -ForegroundColor Red
            return
        }
        # Create and register the scheduled task on the target computer
        Invoke-Command -Session $PSSession -ScriptBlock {
            try {
                # Define local log paths
                # Assessmetn requirement is for this path = C:\myLogs\toptenerrors.txt 
                # -----------------------------------------
                $LogDirectory = "C:\myLogs"
                $LogsFile = "toptenerrors.txt"
                $FullLogsPath = Join-Path $LogDirectory $LogsFile
                # -----------------------------------------

                # Check whether destination folder exists locally
                # -----------------------------------------
                if (Test-Path -LiteralPath $LogDirectory -PathType Container) {
                    Write-Verbose "Logs directory already exists locally."
                }
                else {
                    New-Item -Path $LogDirectory -ItemType Directory -Force |
                        Out-Null

                    Write-Verbose "Logs directory created locally."
                }
                # -----------------------------------------

                # Retrieve the last 10 system errors from Event Viewer
                # -----------------------------------------
                $SystemErrors = Get-WinEvent `
                        -FilterHashtable @{
                            LogName = 'System'
                            Level   = 2
                        } `
                        -ErrorAction Stop |
                        Sort-Object TimeCreated -Descending |
                        Select-Object -First 10 `
                            TimeCreated,
                            ProviderName,
                            Id,
                            LevelDisplayName,
                            Message

                if (-not $SystemErrors) {
                    Write-Warning "No system errors were found on $TargetIPAddress."
                    return
                }
                # Export results to local text file
                # -----------------------------------------
                $SystemErrors |
                    Format-Table -Wrap -AutoSize |
                    Out-String -Width 200 |
                    Set-Content -Path $FullLogsPath -ErrorAction Stop

                Write-Host "System errors exported to $FullLogsPath" -ForegroundColor Green
            }
            catch {
                Write-Error "Unable to retrieve or export system errors. $($_.Exception.Message)"
            }
        }
    }
    Catch {
        Write-Error "Unable to retrieve or export system errors. $($_.Exception.Message)"
    }
    finally {
    # Remove the remote PowerShell session
        if ($PSSession) {
            Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue
        }
    }
# END of Function
}
# Call with - Execute function using target computer IP address
# Get-TopTenSystemErrorsRemote -TargetIPAddress "10.1.1.102"


#------------------------------------------------------------------------------------------------------------------------------------
#------------------------------------------------------------------------------------------------------------------------------------



# Function - Deploy disk cleanUp Task - for remote device (remote PowerShell session0, default to local host
function New-DiskCleanupTask {
    param(
        [string]$TargetIPAddress = "localhost" # Possibly also use the loopback - IP: 127.0.0.1
    )
    # Initialise PSSession - set to null to help with errors
    $PSSession = $null
<#
    # Validate target is localhost or a valid IPv4 address
    if ($TargetIPAddress -ne "localhost") {
        $IPAddressObject = $null
        if (
            -not [System.Net.IPAddress]::TryParse(
                $TargetIPAddress,
                [ref]$IPAddressObject
            ) -or
            $IPAddressObject.AddressFamily -ne
                [System.Net.Sockets.AddressFamily]::InterNetwork
        ) {
            Write-Host "Invalid target. Please provide a valid IPv4 address or localhost." `
                -ForegroundColor Red
            return
        }
    }
#>
    # This could possibly use the function from module "Enter-RemoteConnection"
    # $PSSession = Enter-RemoteConnection $TargetIPAddress

    # For now configuring to create the PSSession here
    $Credential = Get-Credential -Credential Administrator

    # Try a remote PowerShell session
    try {
        $PSSession = New-PSSession -ComputerName $TargetIPAddress -Credential $Credential -ErrorAction Stop
        # Check to make sure the PSSession was established
        if (-not $PSSession) {
            Write-Host "Unable to establish remote session. Exiting function." `
                -ForegroundColor Red
            return
        }
        # Create and register the scheduled task on the target computer
        Invoke-Command -Session $PSSession -ScriptBlock {
        # Invoke-Command -ComputerName $TargetIPAddress -ScriptBlock {

            # Scheduled task action - Execute Disk Cleanup
            $actionToBePerformed = New-ScheduledTaskAction `
                -Execute "cleanmgr.exe" `
                -Argument "/sagerun:1"
            # Schedule task to run every day at 6:00 AM
            $taskTrigger = New-ScheduledTaskTrigger `
                -Daily -At "6:00AM"
            # Run task using SYSTEM account with highest privileges
            $taskPrincipal = New-ScheduledTaskPrincipal `
                -UserId "SYSTEM" `
                -RunLevel Highest
            # Create the scheduled task
            $task = New-ScheduledTask `
                -Action $actionToBePerformed `
                -Trigger $taskTrigger `
                -Principal $taskPrincipal
            # Register the scheduled task
            Register-ScheduledTask `
                -TaskName "Daily Disk Cleanup" `
                -InputObject $task `
                -Force `
                -ErrorAction Stop
            Write-Host "Disk Cleanup task successfully registered on $env:COMPUTERNAME" `
                -ForegroundColor Green
        } -ErrorAction Stop
    }
    catch {
        Write-Host "Error creating or registering Disk Cleanup task: $($_.Exception.Message)" `
            -ForegroundColor Red
    }
    finally {
        # Close Remote PowerShell Session
        if ($PSSession) {
            Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue
            Write-Verbose "Remote PowerShell session closed."
        }
    }
# END of Function
}
# Call with - Execute function using target computer IP address
# New-DiskCleanupTask    # or 
# New-DiskCleanupTask  -TargetIPAddress "10.1.1.102"


#------------------------------------------------------------------------------------------------------------------------------------
#------------------------------------------------------------------------------------------------------------------------------------

<# New-MickAndMacksSDriveGPO- Function that requires manual set up after creation - of GPO script and config

function New-MickAndMacksSDriveGPO {

# Define GPO name
$gpoName = "Map Mick And Macks Shared Drive"

# Create GPO
New-GPO -Name $gpoName `
    -Comment "Maps the Mick and Macks shared folder to drive S"

# Link GPO to the required OU
New-GPLink -Name $gpoName `
    -Target "OU=HR,$((Get-ADDomain).DistinguishedName)"

}
#>
<#
Change OU=HR to the appropriate OU if your domain users are located elsewhere.

Deploy the logon script
Copy the PowerShell script into your domain SYSVOL scripts directory:
\\YOURDOMAIN\SYSVOL\YOURDOMAIN\scripts\Map-MickAndMacksDrive.ps1
#---------------------------------------

Then configure the GPO:
1. Open gpmc.msc.
2. Find Map Mick And Macks Shared Drive.
3. Right-click and select Edit.
4. Navigate to:
   
   User Configuration → Policies → Windows Settings → Scripts (Logon/Logoff)
5. Open Logon.
6. Select PowerShell Scripts.
7. Click Add and select Map-MickAndMacksDrive.ps1.
8. Apply the changes.
#----------------------------------------------------------------------------

Test the mapping
On a domain-joined client computer:
gpupdate /force
#>

# This script will create and copy GPO file to have PowerShell complete the whole task.
# Function has been tested and does work, require some further checks, when time allows.
function New-MickAndMacksSDriveGPO {

    # Define configuration
    # -----------------------------------------
    $GPOName = "Map S: to - Mick And Macks Shared Drive"
    $LocalScript = "C:\Powershell\PSScripts\Map_SDrive_MickandMacks.ps1"

    # Import required modules
    # -----------------------------------------
    Import-Module GroupPolicy -ErrorAction Stop
    Import-Module ActiveDirectory -ErrorAction Stop

    # Get domain information
    # -----------------------------------------
    $Domain = Get-ADDomain
    $DomainDistName = $Domain.DistinguishedName
    $DomainName = $Domain.DNSRoot
    # Define HR OU
    $TargetOU = "OU=HR,$DomainDistName"
    #     $TargetOU = "OU=HR,$DomainDN"

    # Check HR OU exists
    # -----------------------------------------
    Get-ADOrganizationalUnit -Identity $TargetOU -ErrorAction Stop

    # Check mapping script exists
    # -----------------------------------------
    if (-not (Test-Path -LiteralPath $LocalScript)) {
        throw "Mapping script not found: $LocalScript"
    }

    # Create GPO if it doesn't exist
    # -----------------------------------------
    $GPO = Get-GPO -Name $GPOName -ErrorAction SilentlyContinue
    if (-not $GPO) {
        $GPO = New-GPO -Name $GPOName `
            -Comment "Maps mickandmacks_share to drive S"
    }

    # Link GPO to HR OU
    # -----------------------------------------
    # Check whether the GPO is already linked
    $ExistingLink = Get-GPInheritance -Target $TargetOU
    if ($ExistingLink.GpoLinks.DisplayName -notcontains $GPOName) {
        New-GPLink -Name $GPOName `
            -Target $TargetOU
    }

    # Configure GPO permissions - Give all users ("Authenticated Users") access
    # -----------------------------------------
    Set-GPPermission -Name $GPOName `
        -TargetName "Authenticated Users" `
        -TargetType Group `
        -PermissionLevel GpoApply

    # Define SYSVOL paths - 
    # -----------------------------------------
    $GPOGuid = "{$($GPO.Id)}"
    $GPOPath = "\\$DomainName\SYSVOL\$DomainName\Policies\$GPOGuid"
    $ScriptFolder = Join-Path $GPOPath "User\Scripts"
    $LogonFolder = Join-Path $ScriptFolder "Logon"

    # This will be where the script is stored, for GPO
    # Create Logon script directory 
    # -----------------------------------------
    New-Item -Path $LogonFolder `
        -ItemType Directory -Force | Out-Null

    # Copy mapping script into created directory (folder > SYSVOL)
    # Used by The GPO to actually map this on the devices
    # $LocalScript = Wjere this is stored on the server - copy to GPO
    # -----------------------------------------
    Copy-Item -Path $LocalScript `
        -Destination $LogonFolder `
        -Force

    # Configure PowerShell logon script
    # -----------------------------------------
    $PSIniPath = Join-Path $ScriptFolder "psscripts.ini"
    $PSIniContent = @"
[Logon]
0CmdLine=Map_SDrive_MickandMacks.ps1
0Parameters=
"@
    Set-Content -Path $PSIniPath `
        -Value $PSIniContent `
        -Encoding Unicode

    # Register Group Policy script extension
    # -----------------------------------------
    $GPOADPath = "CN=$GPOGuid,CN=Policies,CN=System,$DomainDistName"
    $ScriptCSE = "{42B5FAAE-6536-11D2-AE5A-0000F87571E3}"
    $ScriptTool = "{40B66650-4972-11D1-A7CA-0000F87571E3}"
    $GPOADObject = Get-ADObject -Identity $GPOADPath `
        -Properties gPCUserExtensionNames, versionNumber
    $Extension = "[$ScriptCSE$ScriptTool]"
    if ($GPOADObject.gPCUserExtensionNames -notlike "*$ScriptTool*") {
        $NewExtensions = $GPOADObject.gPCUserExtensionNames + $Extension
        Set-ADObject -Identity $GPOADPath `
            -Replace @{gPCUserExtensionNames = $NewExtensions}
    }

    # I  attemptd to remove this to make the deployment easier, this is now failing
    # Adding back in to check - Pending futher GPO check when able to 
    
    # Update GPO version
    # -----------------------------------------
    $NewVersion = [int]$GPOADObject.versionNumber + 65536
    Set-ADObject -Identity $GPOADPath `
        -Replace @{versionNumber = $NewVersion}
    $GPTIniPath = Join-Path $GPOPath "gpt.ini"
    $GPTContent = Get-Content -Path $GPTIniPath
    $GPTContent = $GPTContent -replace `
        '^Version=.*$', "Version=$NewVersion"
    Set-Content -Path $GPTIniPath `
        -Value $GPTContent `
        -Encoding ASCII

    # Display deployment information
    # -----------------------------------------
    Write-Host "`nGPO deployment completed successfully." -ForegroundColor Green

    Write-Host "GPO Name: $GPOName"
    Write-Host "Target OU: $TargetOU"
    Write-Host "Script: $LocalScript"
    Write-Host "Network Drive: S:"
    Write-Host "Shared Folder: \\Server1\mickandmacks_share"
# END of Function
}
# Call with - Execute function using  - New-MickAndMacksSDriveGPO
# Test the mapping - S: to \\Server1\mickandmacks_share
# On a domain-joined client computer: Sign in > CMD: gpupdate /force > sign out/in 



<# # This is a work inprogress and was going to be used for other modules.
# For now this may not be included, plan to intergrate this with copy to location and then import modules
#>
# Function to copy the System Admin module to the server, from a client
function Add-SystemAdminModule {
    param(
        [Parameter(Mandatory)]
        [System.Management.Automation.Runspaces.PSSession]$PSSession
    )
    # Define module paths
    # -----------------------------------------
    $ModulePath = "C:\Powershell\PSModules\SystemAdmin"
    $ModuleFile = "system_admin.psm1"
    $ClientModulePath = Join-Path $ModulePath $ModuleFile
    $ServerModulePath = Join-Path $ModulePath $ModuleFile
    # -----------------------------------------

    # Check module exists on the client
    # if the client doesn't have the module, then stop
    # Unsure if this is needed as its run from itself, but file path could be  wrong
    # -----------------------------------------
    if (-not (Test-Path -LiteralPath $ClientModulePath)) {
        Write-Host "Module file not found on client: $ClientModulePath" `
            -ForegroundColor Red
        return
    }
    # -----------------------------------------
<#
    Do I want to do this? or do I want to force a new copy for updated versions
    Later checks are maybe $ModuleFile to be passed variable that has version names 
    Module version name may be used throughout the code lifecycle
 #>
    # Check module exists on the server - If the module already exists, stop
    # May need to look at removing this and force this to try to remove the folder and then copy a new version acrosss
    # -----------------------------------------
    $ServerModuleExists = Invoke-Command -Session $PSSession -ScriptBlock {
        param($ServerModulePath)
        Test-Path -LiteralPath $ServerModulePath
    } -ArgumentList $ServerModulePath
    if ($ServerModuleExists) {
        return
    }
    # -----------------------------------------

    # Create destination folder on the server
    # -----------------------------------------
    Invoke-Command -Session $PSSession -ScriptBlock {
        param($ModulePath)
        New-Item -Path $ModulePath -ItemType Directory -Force | Out-Null
    } -ArgumentList $ModulePath
    # -----------------------------------------

    # Copy module from client to server
    # Not using #-force, as check for file already completed. possible look a this later. maybe version control
    # -----------------------------------------
    Copy-Item -Path $ClientModulePath -Destination $ServerModulePath -ToSession $PSSession #-Force

    $ServerModuleCheck = Invoke-Command -Session $PSSession -ScriptBlock {
        param($ServerModulePath)
        Test-Path -LiteralPath $ServerModulePath
    } -ArgumentList $ServerModulePath
    if (-not $ServerModuleCheck) {
        Write-Host "System Aadmin Module was not copied to the server." `
            -ForegroundColor Red
        return
    }
}

<#
# This function was supplied, in Assessment 2, for testing 
# !!!! This function had errors and required updating to be abel to run 
function connect-to-computer{
	param(
        [Parameter(Mandatory)]
		[string]$ServerIP
	)	
	# $ServerIP = Read-Host "Enter the Server IP address (e.g., 192.168.115.165)"

	Write-Host "Starting local WinRM service"
	Enable-PSRemoting -Force -SkipNetworkProfileCheck | Out-Null
	Start-Service WinRM -ErrorAction SilentlyContinue

	Set-Item WSMan:\localhost\Client\TrustedHosts -Value $ServerIP -Force
	Set-NetFirewallProfile -Profile Domain,Public,Private -Enabled False

	Write-Host "=== CONNECTING TO SERVER ===" -ForegroundColor Cyan

	$cred = Get-Credential -Message "Enter the Server Administrator credentials ($ServerIP)"
	$session = New-PSSession -ComputerName $ServerIP -Credential $cred

   	# Enter-PSSession -Session $session  # This enter session is to hard to deal with and cant be used to confirm anything

    # Return the session and then use this to write the logs
    # PSSessions connected to run scripts then use the same session to write the log
    return $session
}

#>

Export-ModuleMember -Function @(
    'Write-ServerLog',
    'Test-ServerLog', 
    'New-DomainController',
    'Set-DNSConfig',
    'Enter-RemoteConnection',
    'New-ADOU',
    'New-ADUserAccount',
    'New-ADOUFromCSV',
    'New-ADUserFromCSV',
    'New-ADComputerObjectFromServer',
    'New-DhcpService',
    'Get-TopTenSystemErrorsRemote',
    'New-DiskCleanupTask',
    'New-MickAndMacksSDriveGPO',
    'Add-SystemAdminModule'
)

#     'New-DomainController',
#    'Add-SystemAdminModule',    # Not required for assignment, used in ADUC Functions for OU's and Users
#    'New-ADComputerObjectFromClient', # Not required for assignment 


