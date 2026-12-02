


# Function 2 Part 2 - Promote Domian controller 
# dmmicksandmacks.local
function New-DNSConfig {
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

















# -------------------------------------
Invoke-Command -Session $PSSession -ScriptBlock {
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
