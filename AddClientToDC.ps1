
#1. Adding a computer object to the Active Directory

$domainDistinguishedName = (Get-ADDomain).distinguishedname

New-ADComputer `
    -Name "ClientPC01" `
    -SamAccountName "W11Clinet1" `
    -Path "CN=Computers,$domainDistinguishedName"


# Can be checked with 
Get-ADComputer -filter '*'


#2. Making the client join the Domain Controller

Get

