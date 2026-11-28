
#1. Adding a computer object to the Active Directory
# ====================================================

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