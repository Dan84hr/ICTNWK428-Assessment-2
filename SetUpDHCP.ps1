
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




