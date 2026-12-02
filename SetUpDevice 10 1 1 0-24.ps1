# ======================================
# Set up Server1
# ======================================

<# Scrpits and Logs - Files and Folder Paths

    - C:\Powershell\PSModules\SystemAdmin
    - C:\Powershell\PSModules\SystemAdmin\system_admin.psm1
    - C:\Powershell\Logs
    - C:\myLogs
    - C:\Powershell\Logs\ServerActivityLog.txt
    - C:\myLogs\toptenerrors.txt
    - C:\Powershell\PSScripts
    - C:\Powershell\PSScripts\Map_SDrive_MickandMacks.ps1
    - \\SERVER1\mickandmacks_share (\\10.1.1.3\mickandmacks_share)

#>

# This could be used to set the IP address of the server    
    New-NetIPAddress `
        -InterfaceAlias "Ethernet0" `
        -IPAddress 10.1.1.3 `
        -PrefixLength 24 `
        -DefaultGateway 10.1.1.2

Set-DnsClientServerAddress `
    -InterfaceAlias "Ethernet0" `
    -ServerAddresses 10.1.1.3

Get-NetIPConfiguration -InterfaceAlias "Ethernet0"

Get-NetIPAddress -AddressFamily IPv4

New-Item -Path "C:\Powershell\PSModules\SystemAdmin" -ItemType Directory -force
New-Item -Path "C:\Powershell\PSModules\ExecuteOnServer" -ItemType Directory -force
New-Item -Path "C:\Powershell\PSScripts" -ItemType Directory -force
New-Item -Path "C:\Powershell\CSV"-ItemType Directory -force
New-Item -Path "C:\mickandmacks_share"-ItemType Directory -force

Set-ExecutionPolicy RemoteSigned -Scope LocalMachine


Enable-PSRemoting -force

# Trust all devices in the 10.1.1.x range
Set-item wsman:\localhost\client\trustedhosts -value 10.1.1.102 -Concatenate -Force
Set-Item WSMan:\localhost\Client\TrustedHosts -Value "10.1.1.*" -Concatenate -Force

get-item wsman:\localhost\client\trustedhosts

Enable-NetFirewallRule -DisplayGroup "File and Printer Sharing"

Set-NetFirewallProfile -profile Domain,Public,Private -Enabled True 

set-netfirewallrule -name "WINRM-HTTP-IN-TCP" -Enable true

get-netfirewallrule "WINRM-HTTP-in-tcp"

restart-service WINRM

get-service -name WINRM

Get-NetIPAddress -AddressFamily IPv4

Get-NetFirewallRule -DisplayGroup "File and Printer Sharing" |
Where-Object DisplayName -Like "*Echo Request*" |
Select-Object DisplayName, Enabled, Profile

#==========================================================================


Test-Connection 10.1.1.102




# ------------------------------------------------------------------------------------
# ------------------------------------------------------------------------------------

New-PSSession -ComputerName 10.1.1.102 -Credential Administrator

# ======================================
# Set up Win 11
# ======================================
# other ways to remote in PS Session

<# Scrpits and Logs - Files and Folder Paths

    - C:\Powershell\PSModules\SystemAdmin
    - C:\Powershell\PSModules\ExecuteOnServer
    - C:\Powershell\CSV
    - C:\Powershell\PSModules\SystemAdmin\system_admin.psm1
    - C:\Powershell\PSModules\ExecuteOnServer\ExecuteOnServer.psm1
        # This was slightly modified for use in Assessment 2
    - C:\Powershell\CSV\adusers.csv

    - C:\Powershell\PSScripts
    - C:\Powershell\PSScripts\Map_SDrive_MickandMacks.ps1
    - \\SERVER1\mickandmacks_share (\\10.1.1.3\mickandmacks_share)
#>


New-NetIPAddress `
    -InterfaceAlias "Ethernet0" `
    -IPAddress 10.1.1.102 `
    -PrefixLength 24 `
    -DefaultGateway 10.1.1.2

Set-DnsClientServerAddress `
    -InterfaceAlias "Ethernet0" `
    -ServerAddresses 10.1.1.3

Get-NetIPConfiguration -InterfaceAlias "Ethernet0"

Get-NetIPAddress -AddressFamily IPv4


New-Item -Path "C:\Powershell\PSModules\SystemAdmin" -ItemType Directory -force
New-Item -Path "C:\Powershell\PSModules\ExecuteOnServer" -ItemType Directory -force
New-Item -Path "C:\Powershell\PSScripts" -ItemType Directory -force
New-Item -Path "C:\Powershell\CSV"-ItemType Directory -force


Set-NetConnectionProfile -InterfaceAlias "Ethernet0" -NetworkCategory Private

Set-ExecutionPolicy RemoteSigned -Scope LocalMachine

Enable-PSRemoting -force

Set-item wsman:\localhost\client\trustedhosts -value 10.1.1.3

get-item wsman:\localhost\client\trustedhosts

Enable-NetFirewallRule -DisplayGroup "File and Printer Sharing"

Set-NetFirewallProfile -profile Domain,Public,Private -Enabled True 

set-netfirewallrule -name "WINRM-HTTP-IN-TCP" -Enable true

get-netfirewallrule "WINRM-HTTP-in-tcp"

restart-service WINRM

get-service -name WINRM

Get-NetIPAddress -AddressFamily IPv4

Get-NetFirewallRule -DisplayGroup "File and Printer Sharing" |
Where-Object DisplayName -Like "*Echo Request*" |
Select-Object DisplayName, Enabled, Profile

# Enable admin account, will be disabled by default
Enable-LocalUser -Name "Administrator"
$Password = Read-Host "Enter the new Administrator password" -AsSecureString
Set-LocalUser `
    -Name "Administrator" `
    -Password $Password

Get-LocalUser -Name Administrator

#==========================================================================

Test-Connection 10.1.1.3

# ----------------------------------------
New-PSSession -ComputerName 10.1.1.3 -Credential Administrator
Get-PSSession
Enter-PSSession -Id 2
Remove-PSSession -Id 2
Exit-PSSession
# ----------------------------------------
Get-NetIPAddress -AddressFamily IPv4
# -----------------------------------------



# ------------------------------------------------------------------------------------
# ------------------------------------------------------------------------------------


# Directory paths
$DirectoryPaths = @(
    "C:\Powershell\PSModules\SystemAdmin"
    "C:\Powershell\PSModules\ExecuteOnServer"
    "C:\Powershell\PSScripts"
    "C:\Powershell\CSV"
)
function New-Directory {
    param(
        $DirectoyPath
    )
    if (-not (Test-Path -LiteralPath $DirectoyPath)) {
        New-Item -Path $ModulePath -ItemType Directory -Force | Out-Null
    }
}
# Create directories
foreach ($DirectoryPath in $DirectoryPaths) {
    New-Directory -DirectoryPath $DirectoryPath
}
New-Item -Path "C:\Powershell\PSModules\SystemAdmin" -ItemType Directory -force
New-Item -Path "C:\Powershell\PSModules\ExecuteOnServer" -ItemType Directory -force
New-Item -Path "C:\Powershell\PSScripts" -ItemType Directory -force
New-Item -Path "C:\Powershell\CSV"-ItemType Directory -force


New-Item -Path $ModulePath -ItemType Directory -force



function startPSSession{
    param(
        [String]$trgIPAddress
    )
    Enter-PSSession -ComputerName $trgIPAddress -Credential Administrator
} 
StartPSSession 10.1.1.3


