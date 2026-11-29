
# Function - Configure new DHCP services
#------------------------------------------------------------------
function New-dhcpService {
# DHCP network configuration
    $networkIp = "10.1.1.0"
    $startRange = "10.1.1.100"
    $endRange = "10.1.1.200"
    $subnetMask = "255.255.255.0"


    # Function 1 - Retrieve server IP address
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

    # Function 2 - Install DHCP Windows feature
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

    # Function 3 - Authorise DHCP server
    #------------------------------------------------------------------
    function Set-ServerAuthorisation {
        $serverIP = Get-ServerIPAddress
        $serverName = (Get-ADDomain).InfrastructureMaster
        # Server name is the FQDN for the server - Build this from server veriables: 'env:Comp' + "ADDomain.DNSRoot"
        # $serverName = "$($env:COMPUTERNAME).$((Get-ADDomain).DNSRoot)"

<# #Original script, now using 'If' to check if this is already authorised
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
<#      # Using a more simplefied version of the if statement 
        if (-not ($authorisedServers | Where-Object {
            $_.DnsName -eq $serverName
        })) {
            # Create Server Authoriseation
            Add-DhcpServerInDC `
                -DnsName $serverName `
                -IPAddress $serverIP `
                -ErrorAction Stop
            Write-Host "DHCP server authorised successfully." -ForegroundColor Green
        }
        else {
            Write-Host "DHCP server is already authorised." -ForegroundColor Yellow
        }
#>
    }
    #------------------------------------------------------------------

    # Function - Configure DHCP IP ranges
    #------------------------------------------------------------------
    function Set-ipRangesForClients {
        # Check existing DHCP scopes
<#
        $existingScope = Get-DhcpServerv4Scope |
            Where-Object {
                $_.ScopeId -eq $networkIp
            }
        if (-not $existingScope) {
#>
        if (-not (Get-DhcpServerv4Scope -ScopeId $networkIp)) {
            Add-DhcpServerv4Scope `
                -Name "ClientIPaddresses" `
                -StartRange $startRange `
                -EndRange $endRange `
                -SubnetMask $subnetMask `
                -State Active
            Write-Host "DHCP IP scope created successfully." -ForegroundColor Green
        }
        else {
            Write-Host "DHCP scope already exists." -ForegroundColor Yellow
        }
    }
    #------------------------------------------------------------------

    # Function 5 - Configure DHCP client options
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



New-dhcpService    




#============================================================================
#============================================================================


# Function - Configure new DHCP services 
function New-dhcpService {
    $networkIp = "192.168.20.0"
    function Get-ServerIPAddress{          
      return ((Get-NetIPAddress -AddressFamily IPv4) | Where-Object {
            $_.InterfaceAlias -notlike "*Loopback*"
        }).IPAddress    
    }
    function Get-dhcpWindowsFeature {
        $feature = Get-WindowsFeature -Name DHCP
        if(-not $feature.Installed -eq $true){
            Install-WindowsFeature -Name DHCP -IncludeManagementTools -verbose
            Write-Host "dhcp feature installed" -ForegroundColor Green
        }    
    }
    function Set-ServerAuthorisation {    
        Add-DhcpServerInDC -dnsname ((Get-ADDomain).InfrastructureMaster) `
        -IPAddress (Get-ServerIPAddress)    
    }
    function Set-ipRangesForClients {       
        Add-DhcpServerv4Scope -Name "ClientIPaddresses" `
        -StartRange "192.168.20.20" `
        -EndRange "192.168.20.30" `
        -SubnetMask "255.255.255.0" `
        -State Active
    }
    function Set-dhcpClientOption{
        Set-DhcpServerv4OptionValue `
        -ScopeId $networkIp `
        -DnsServer $(Get-ServerIPAddress) `
        -dnsDomain ((Get-ADForest).RootDomain)
    }
    # Call 1st Function
    write-host "Running install windows feature"
    Get-dhcpWindowsFeature
    # Call 2nd Function
    write-host "Running authorize"
    Set-ServerAuthorisation
    # Call 3rd Function
    write-host "Running ipranges"
    Set-ipRangesForClients
    # Call 4th Function
    write-host "Running client option"
    Set-dhcpClientOption
    # Call 5th Function
    write-host "restarting"
    Restart-Service dhcp
}


New-dhcpService




















## ===========================================================================================
## ===========================================================================================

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




