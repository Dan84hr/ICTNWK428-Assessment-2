
# -------------------------------------

Invoke-Command -Session $PSSession -ScriptBlock {

    Get-NetIPAddress

    Set-DnsClientServerAddress -InterfaceAlias Ethernet0 -ServerAddresses 192.168.20.3

# Thsi could be used to set the IP address of the server    
<#    New-NetIPAddress `
        -InterfaceAlias "Ethernet0" `
        -IPAddress 192.168.20.3 `
        -PrefixLength 24 `
        -DefaultGateway 192.168.20.2
#>

    get-service DNS | Select-Object name,displayname,status

    set-service -Name DNS -StartupType Automatic

# This is a Check that could be used after this is created
<#    Get-DnsServerZone | Where-Object {
        $_.Zonename -notlike "*.arpa"
    }
#>

    Add-DnsServerPrimaryZone `
        -NetworkId "192.168.20.0/24" `
        -ReplicationScope Domain `
        -DynamicUpdate Secure

# This is a Check that could be used after this is created
<#    Get-DnsServerZone | Where-Object {
        $_.Zonename -like "*168.192.in-addr.arpa"
    }
#>

    Add-DnsServerResourceRecordPtr `
    -ZoneName "20.168.192.in-addr.arpa" `
    -Name "3" `
    -PtrDomainName "Server1.dmmicksandmacks.local"

# This is a Check that could be used after this is created
#    Get-DnsServerResourceRecord -ZoneName "20.168.192.in-addr.arpa"

} 


nslookup Server1
nslookup Server1.dmmicksandmacks.local
nslookup 192.168.20.3


# --------------------------------------------------------------------------
# --------------------------------------------------------------------------

    Get-NetIPAddress

    Set-DnsClientServerAddress -InterfaceAlias Ethernet0 -ServerAddresses 192.168.20.3

    get-service DNS | Select-Object name,displayname,status

    set-service -Name DNS -StartupType Automatic

    Get-DnsServerZone | Where-Object {

        $_.Zonename -notlike "*.arpa"
    }

    Add-DnsServerPrimaryZone `
        -NetworkId "192.168.20.0/24" `
        -ReplicationScope Domain `
        -DynamicUpdate Secure

    Get-DnsServerZone | Where-Object {
v
        $_.Zonename -like "*168.192.in-addr.arpa"
    }

    Add-DnsServerResourceRecordPtr `
    -ZoneName "20.168.192.in-addr.arpa" `
    -Name "3" `
    -PtrDomainName "Server1.dmmicksandmacks.local"

    Get-DnsServerResourceRecord -ZoneName "20.168.192.in-addr.arpa"
