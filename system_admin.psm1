
# Function to copy the System Admin module to the server, from a client
function Install-SystemAdminModule {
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
    Later checks are maybe $ModuleFile to tbe a passed variable that has version names 
    Module version name may be used throughout the code
 #>
    # Check module exists on the server
    # if the module already exists, stop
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
function New-DomainController {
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
            # -----------------------------------------
            # Forest added, Now add DNS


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
    # -----------------------------------------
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
    # $ServerIP = "192.168.20.3" # Already defined at the start of the function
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
}
    # -----------------------------------------


# ---------------------------------------------------------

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
            Write-Host "Organisational Unit '$newOUName' successfully created." `
                -ForegroundColor Green
        }
        catch {
            Write-Host "Unable to create Organisational Unit '$newOUName': $($_.Exception.Message)" `
                -ForegroundColor Red
        }
    }
    else {
        Write-Host "Organisational Unit '$NewOUName' already exists." `
            -ForegroundColor Yellow
    }
}

# Function to create new AD Users
function New-ADUserAccount{
    param(
    [string] $newADUserFirstname,
    [string] $newADUserLastname,
    [string] $accountOUName,
    [string] $newOUDescription
    )
    $userfullname = "$($newADUserFirstname) $($newADUserLastname)" 
    $samaccountname = "$($newADUserFirstname).$($newADUserLastname)"

    $domainDNSRoot = Get-ADDomainInfo -addomainProperty "DNSRoot"
    $domainDistName = (Get-ADDomain).DistinguishedName
    $pricipalname = "$($samaccountname)@$($domainDNSRoot.DNSRoot)"

    if (-not (Test-ADOU -NewOUName $accountOUName)) {
        New-ADOU -NewOUName $accountOUName -NewOUDescription $NewOUDescription
    }
    else {
        Write-Host "Organisational Unit '$NewOUName' already exists." `
            -ForegroundColor Yellow
    }
    if (Test-ADUser -samaccountname $samaccountname) {
            write-host "User account for $($samaccountname) already exists in ADUC" -ForegroundColor Yellow
    }
    else {
        New-ADUser -GivenName $newADUserFirstname `
            -Surname $newADUserLastname `
            -Name $userfullname `
            -DisplayName $userfullname `
            -SamAccountName $samaccountname `
            -UserPrincipalName $pricipalname `
            -AccountPassword (ConvertTo-SecureString "Password1" -AsPlainText -Force) `
            -Path "OU=$accountOUName,$domainDistName" `
            -Enabled $true `
            -ErrorAction Stop
            # -AccountPassword (ConvertTo-SecureString (Read-Host "please enter password") -AsPlainText -Force) `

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
                -NewOUDescription $ADOU.Description
        }
    }
}

# Import CSV file containing new AD User details
# -----------------------------------------
function New-ADUserFromCSV 
{
    param(
        [string]$CSVPath = "C:\adusers.csv"
    )
    Import-Module "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" -Force
    # Import CSV file
    $AllADUsersToBeAdded = @(
                        Import-Csv -LiteralPath $CSVPath -ErrorAction Stop
                    )
    # Establish remote PowerShell session
    $Credential = Get-Credential -Credential Administrator
    $PSSession = New-PSSession `
        -ComputerName 192.168.20.3 `
        -Credential $Credential
    # Check / Copy SystemAdmin module on/to remote server
    Install-SystemAdminModule -PSSession $PSSession
    # Create AD user accounts on domain controller
    Invoke-Command -Session $PSSession `
        -ArgumentList (,$AllADUsersToBeAdded) `
        -ScriptBlock {
        param($AllADUsersToBeAdded)
        # Import required modules
        Import-Module ActiveDirectory
        Import-Module "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" -Force
        # Create AD user accounts
        foreach ($ADUser in $AllADUsersToBeAdded) {
            New-ADUserAccount `
                -newADUserFirstname $ADUser.Firstname `
                -newADUserLastname $ADUser.Surname `
                -accountOUName $ADUser.OU `
                -newOUDescription $ADUser.Description
        }
    }
    # Close remote PowerShell session
    Remove-PSSession -Session $PSSession
}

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

$PSSession = Enter-RemoteConnection -TargetIPAddress "192.168.20.3"
#>
# Function to create a new computer object in Active Directory
# Running from the server (Domain Controller) and invoking commands on the client

function New-ADComputerObjectFromServer {
    param(
        [System.Management.Automation.Runspaces.PSSession]$PSSession,
        [Parameter(Mandatory = $true)]
        [string]$ClientIPAddress,
        [string]$ComputerOU = "CN=Computers"
        # default OU(CN) for computer location, if not specify an OU when calling
    )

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
            $PSSession = New-PSSession `
                -ComputerName $ClientIPAddress `
                -Credential (Get-Credential -Credential Administrator) `
                -ErrorAction Stop
        }
    }
    # -----------------------------------------------------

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

    # Add the device to the Domaim (current DC server Domain)
    # -----------------------------------------------------        
    # Retrieve domain information (Locally, from server)
    $DomainName = (Get-ADDomain).DNSRoot
    # Workstation (target device) Admin creds
    # $WSCredential = Get-Credential -Credential Administrator
    $DomainCredential = Get-Credential `
        -UserName "$((Get-ADDomain).NetBIOSName)\Administrator"
        # Add the device to the Domain ( Remote PSSession to client)
 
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

    # Remove the old PowerShell session
    Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue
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
        Write-Host "Client is still restarting..." -ForegroundColor Yellow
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
function New-dhcpService {
    $networkIp = "192.168.20.0"
    function get-this-srvrIPAddr{          
      return ((Get-NetIPAddress -AddressFamily IPv4) | Where-Object {
            $_.InterfaceAlias -notlike "*Loopback*"
        }).IPAddress    
    }
    function get-dhcp-windowsFeature {
        $feature = Get-WindowsFeature -Name DHCP
        if(-not $feature.Installed -eq $true){
            Install-WindowsFeature -Name DHCP -IncludeManagementTools -verbose
            Write-Host "dhcp feature installed" -ForegroundColor Green
        }    
    }
    function authorize-this-server {    
        Add-DhcpServerInDC -dnsname ((Get-ADDomain).InfrastructureMaster) `
        -IPAddress (get-this-srvrIPAddr)    
    }
    function set-ipRangesForClients {       
        Add-DhcpServerv4Scope -Name "ClientIPaddresses" `
        -StartRange "192.168.20.20" `
        -EndRange "192.168.20.30" `
        -SubnetMask "255.255.255.0" `
        -State Active
    }
    function set-dhcp-client-option{
        Set-DhcpServerv4OptionValue `
        -ScopeId $networkIp `       
        -DnsServer $(get-this-srvrIPAddr) `
        -dnsDomain ((Get-ADForest).RootDomain)
    }
    # Call 1st Function
    write-host "Running install windows feature"
    get-dhcp-windowsFeature
    # Call 2nd Function
    write-host "Running authorize"
    authorize-this-server
    # Call 3rd Function
    write-host "Running ipranges"
    set-ipranges-forClients
    # Call 4th Function
    write-host "Running client option"
    set-dhcp-client-option
    # Call 5th Function
    write-host "restarting"
    Restart-Service dhcp
}


Export-ModuleMember -Function @(
    'Install-SystemAdminModule',
    'Write-ServerLog', 
    'Install-DomainController',
    'Enter-RemoteConnection',
    'New-ADOUFromCSV',
    'New-ADUserFromCSV',
    'New-ADComputerObjectFromServer',
    'New-dhcpService',
    'Get-XXX',
    'Get-XXX',
    'Get-XXX'

#    'New-ADComputerObjectFromClient', # Not required for assignment 
)
