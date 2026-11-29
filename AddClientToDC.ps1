
#1. Adding a computer object to the Active Directory
# ====================================================

# Function to create a new computer object in Active Directory
# Running from a client so will invoke the commands


function New-ADComputerObject {
    param(
        [System.Management.Automation.Runspaces.PSSession]$PSSession,
        [string]$ComputerName,
        [string]$SamAccountName,
        [string]$ComputerOU = "CN=Computers" # default to OU(CN) = "CN=Computers"
    )
    # device is not domain joined so this will not be able to use the remote connection function 
    # -----------------------------------------------------
    $PSSession = Get-PSSession | Where-Object {
        $_.ComputerName -eq "192.168.20.3" -and
        $_.State -eq "Opened"
    }
    # Create a new session if one does not already exist
    if (-not $PSSession) {
    $PSSession = New-PSSession `
        -ComputerName "192.168.20.3" `
        -Credential (Get-Credential -Credential Administrator) `
        -ErrorAction Stop
    }
    # -----------------------------------------------------

    # Execute commands on the domain controller
    # -----------------------------------------------------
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
    # -----------------------------------------------------
}

# This will be called with this and need a PSSession
New-ADComputerObject `
    -PSSession $PSSession `
    -ComputerName "W11Client1" `
    -SamAccountName "W11Client1"


    # This will be called with this and need a PSSession
New-ADComputerObject `
    -PSSession $PSSession `
    -ComputerName "ClientPC01" `
    -SamAccountName "ClientPC01"



# where will this be run from?

$domainDistinguishedName = (Get-ADDomain).distinguishedname

# New-ADComputer -Name "ClientPC01" -SamAccountName "W11Clinet1" -Path "CN=Computers,$domainDistinguishedName"
New-ADComputer `
    -Name "ClientPC01" `
    -SamAccountName "W11Client1" `
    -Path "CN=Computers,$domainDistinguishedName"


# Can be checked with 
Get-ADComputer -filter '*'

# ====================================================
#2. Making the client join the Domain Controller
# ====================================================


# Check if you need to look at DNS settings
<#
Get-DNSClientServerAddress -AddressFamily IPv4
 Set-DnsClientServerAddress -InterfaceAlias "Ethernet0" -ServerAddresses 192.168.20.3

Get-DNSClientServerAddress -AddressFamily IPv4
Set-DnsClientServerAddress `
    -InterfaceAlias "Ethernet0" `
    -ServerAddresses 192.168.20.3
#>

# Connect to domain controller to get domain name as varible
# possibly need to test for connection and PSSession or if not - make one
$DomainName = Invoke-Command -Session $PSSession -ScriptBlock {
    (Get-ADDomain).DNSRoot
}
# Retrieve domain administrator credentials
$WSCredential = Get-Credential -Credential Administrator
# Join the computer to the domain
Add-Computer `
    -DomainName $DomainName `
    -Credential $WSCredential `
    -Restart

<#
Add-Computer `
    -DomainName "dmmicksandmacks.local" `
    -Credential (Get-Credential)
    -Restart
#>

$ADComputers = Invoke-Command -Session $PSSession -ScriptBlock {
                Get-ADComputer -Filter "*"
            }

Write-host $ADComputers


# ====================================================
#3. Both together 
# ====================================================


#1. Adding a computer object to the Active Directory and domina to device 
# ====================================================

# Function to create a new computer object in Active Directory
# Running from a client so will invoke the commands


function New-ADComputerObjectFromClient {
    param(
        [System.Management.Automation.Runspaces.PSSession]$PSSession,
        [string]$ComputerName,
        [string]$SamAccountName,
        [string]$ComputerOU = "CN=Computers" # default to OU(CN) = "CN=Computers"
    )
    # device is not domain joined so this will not be able to use the remote connection function 
    # -----------------------------------------------------
    $PSSession = Get-PSSession | Where-Object {
        $_.ComputerName -eq $TargetIPAddress -and
        $_.State -eq "Opened"
    } | Select-Object -First 1
    # Create a new session if one does not already exist
    if (-not $PSSession) {
    $PSSession = New-PSSession `
        -ComputerName "192.168.20.3" `
        -Credential (Get-Credential -Credential Administrator) `
        -ErrorAction Stop
    }
    # -----------------------------------------------------

    # Execute commands on the domain controller
    # -----------------------------------------------------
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
    # -----------------------------------------------------

    # Retrieve domain information
    # -----------------------------------------------------
    $DomainName = Invoke-Command -Session $PSSession -ScriptBlock {
        (Get-ADDomain).DNSRoot
    }
    # -----------------------------------------------------

    # Join local computer to the domain
    # -----------------------------------------------------
    # Retrieve domain administrator credentials
    $WSCredential = Get-Credential -Credential Administrator
    # Join the computer to the domain and restart
    Add-Computer `
        -DomainName $DomainName `
        -Credential $WSCredential `
        -ErrorAction Stop `
        -Restart
    # -----------------------------------------------------

<#
    # Retrieve AD computer objects
    # This may not be needed - Usign to confirm for TS
    # -----------------------------------------------------
    $ADComputers = Invoke-Command -Session $PSSession -ScriptBlock {
        Get-ADComputer -Filter "*"
    }
    Write-Host $ADComputers
    # -----------------------------------------------------
#>
}

# This will be called with this and need a PSSession
New-ADComputerObjectFromClient `
    -PSSession $PSSession `
    -ComputerName "W11Client1" `
    -SamAccountName "W11Client1"
    # This will be called with this and need a PSSession
New-ADComputerObject `
    -PSSession $PSSession `
    -ComputerName "ClientPC01" `
    -SamAccountName "ClientPC01"


