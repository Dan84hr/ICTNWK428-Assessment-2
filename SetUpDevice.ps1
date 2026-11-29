# ======================================
# Set up Server1
# ======================================

# Get-NetIPAddress -AddressFamily IPv4

# This could be used to set the IP address of the server    
<#    New-NetIPAddress `
        -InterfaceAlias "Ethernet0" `
        -IPAddress 192.168.20.3 `
        -PrefixLength 24 `
        -DefaultGateway 192.168.20.2

Set-DnsClientServerAddress `
    -InterfaceAlias "Ethernet0" `
    -ServerAddresses 192.168.20.3

Get-NetIPConfiguration -InterfaceAlias "Ethernet0"

Get-NetIPAddress -AddressFamily IPv4
#>

# ------------

Test-Connection 192.168.20.102

Enable-PSRemoting -force

Set-item wsman:\localhost\client\trustedhosts -value 192.168.20.102

get-item wsman:\localhost\client\trustedhosts

Enable-NetFirewallRule -DisplayGroup "File and Printer Sharing"

Set-NetFirewallProfile -profile Domain,Public,Private -Enabled True 

set-netfirewallrule -name "WINRM-HTTP-IN-TCP" -Enable true

get-netfirewallrule "WINRM-HTTP-in-tcp"

restart-service WINRM

get-service -name WINRM

#---------

$ModulePath = "C:\Powershell\PSModules\SystemAdmin"
if (-not (Test-Path -LiteralPath $ModulePath)) {
    New-Item `
        -Path $ModulePath `
        -ItemType Directory `
        -Force | Out-Null
}

Get-NetFirewallRule -DisplayGroup "File and Printer Sharing" |
Where-Object DisplayName -Like "*Echo Request*" |
Select-Object DisplayName, Enabled, Profile

# ------------------------------------------------------------------------------------
# ------------------------------------------------------------------------------------

New-PSSession -ComputerName 192.168.20.102 -Credential Administrator

# ======================================
# Set up Win 11
# ======================================
# other ways to remote in PS Session
function startPSSession{
    param(
        [String]$trgIPAddress
    )
    Enter-PSSession -ComputerName $trgIPAddress -Credential Administrator
} 
StartPSSession 192.168.20.3
# ----------------------------------------
New-PSSession -ComputerName 192.168.20.3 -Credential Administrator
Get-PSSession
Enter-PSSession -Id 2
Remove-PSSession -Id 2
Exit-PSSession
# ----------------------------------------
Get-NetIPAddress -AddressFamily IPv4
# -----------------------------------------

Test-Connection 192.168.20.3

Enable-PSRemoting -force

Set-item wsman:\localhost\client\trustedhosts -value 192.168.20.3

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
# ------------------------------------------
$ModulePath = "C:\Powershell\PSModules\SystemAdmin"
if (-not (Test-Path -LiteralPath $ModulePath)) {
    New-Item `
        -Path $ModulePath `
        -ItemType Directory `
        -Force | Out-Null
}

# This could be used to set the IP address of the server    
<#    New-NetIPAddress `
        -InterfaceAlias "Ethernet0" `
        -IPAddress 192.168.20.102 `
        -PrefixLength 24 `
        -DefaultGateway 192.168.20.2

Set-DnsClientServerAddress `
    -InterfaceAlias "Ethernet0" `
    -ServerAddresses 192.168.20.3

Get-NetIPConfiguration -InterfaceAlias "Ethernet0"

Get-NetIPAddress -AddressFamily IPv4

# ------------------------------------------
#>

