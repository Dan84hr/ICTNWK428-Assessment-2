<#
# -------------------------------------------------------------------------------------------------------------
# -------------------------------------------------------------------------------------------------------------
Enter-PSSession (New-PSSession -ComputerName 192.168.20.3 -Credential (Get-Credential))

$newPS_Session = Enter-PSSession (
                    New-PSSession -ComputerName 192.168.20.3 -Credential (Get-Credential)
                    )
$PS_Session = Enter-PSSession (
                    New-PSSession -ComputerName 192.168.20.3 -Credential Administrator
                    )
$PS_Session = New-PSSession -ComputerName 192.168.20.3 -Credential Administrator

$Credential = Get-Credential -Credential Administrator
$PS_Session = New-PSSession -ComputerName 192.168.20.3 -Credential $Credential
Enter-PSSession -session $PSSession
# -------------------------------------------------------------------------------------------------------------
# -------------------------------------------------------------------------------------------------------------
#>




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
    Write-Verbose "Client computer is joined to: $($ComputerInfo.Domain)"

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
            Write-Verbose "Computer $ComputerName exists in Active Directory."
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
        Write-Verbose "Error checking Active Directory: $($_.Exception.Message)"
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
        Write-Verbose "Remote PowerShell session established successfully."
        return $PSSession
    }
    catch {
        Write-Host "Error trying to connect to remote computer: $($_.Exception.Message)" -ForegroundColor Red
    }
    # Do we need to now actuall enter the session???
    # Enter-PSSession -session $PSSession
}




# -------------------------------------------------------------------------------------------------------------
# -------------------------------------------------------------------------------------------------------------









# Function to establish a PowerShell remote session 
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

Export-ModuleMember -Function Enter-RemoteConnection




# ===================================================================================
Alternate method with installing AD module on host/client
# ===================================================================================

function Enter-RemoteConnection {
    param(
        [string]$TargetIPAddress
    )
    # Required Checks - Check whether the client computer is domain-joined and in DC
    # variable used to check CimInstance at required Class Name
    $ComputerInfo = Get-CimInstance -ClassName Win32_ComputerSystem
    $ComputerName = $ComputerInfo.Name
    $ComputerDomainJoined = $ComputerInfo.PartOfDomain

    # Check if connect to domain
    if (-not $ComputerDomainJoined) {
        Write-Host "Computer is not joined to a domain. Cannot establish remote connection." -ForegroundColor Red
        return
    }
    # The If (-not) passed so this is domain joined - Continue
    Write-Host "Client computer is joined to: $($ComputerInfo.Domain)" -ForegroundColor Green

    # Import Active Directory module - Required for next checks to Domian Controller
    Import-Module ActiveDirectory -ErrorAction Stop -verbose
    # Check whether client computer exists in Active Directory
    try {
        $ADComputer = Get-ADComputer `
            -Filter "Name -eq '$ComputerName'" `
            -Server $ComputerInfo.Domain `
            -ErrorAction Stop
        if ($ADComputer) {
            Write-Host "Computer $ComputerName exists in Active Directory." -ForegroundColor Green
        }
        else {
            Write-Host "Computer $ComputerName was not found in Active Directory." -ForegroundColor Red
            return
        }
    }
    catch {
        Write-Host "Error checking Active Directory: $($_.Exception.Message)" -ForegroundColor Red
        return
    }
    ## Check have passed - Now establis connection 

    # Request credentials (Admin creds - Alternate methods a commented out)
    # $Credential = Get-Credential
    $Credential = Get-Credential -Credential Administrator

    # Establish remote PowerShell session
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


Export-ModuleMember -Function Enter-RemoteConnection



# ===================================================================================
# ===================================================================================



<#
function Enter-RemoteConnection{
    param(    
        [string]$TargetIPAddress
    )
    # Check whether the client computer is domain-joined - variable used to check CimInstance at required Class Name
    $ComputerInfo = Get-CimInstance -ClassName Win32_ComputerSystem
    # check if connect to domain
    if($ComputerInfo.PartOfDomain){  
        Write-Host "Client computer is joined to: $($ComputerInfo.Domain)" -ForegroundColor Green     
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
    }
}
#>


# -------------------------------------------------------------------------------------------------------------
# -------------------------------------------------------------------------------------------------------------


Enter-PSSession (New-PSSession -ComputerName 192.168.20.3 -Credential (Get-Credential))

$newPS_Session = Enter-PSSession (
                    New-PSSession -ComputerName 192.168.20.3 -Credential (Get-Credential)
                    )
$PS_Session = Enter-PSSession (
                    New-PSSession -ComputerName 192.168.20.3 -Credential Administrator
                    )
$PS_Session = New-PSSession -ComputerName 192.168.20.3 -Credential Administrator



$Credential = Get-Credential -Credential Administrator
$PS_Session = New-PSSession -ComputerName 192.168.20.3 -Credential $Credential
Enter-PSSession -session $PSSession

# -------------------------------------------------------------------------------------------------------------
# -------------------------------------------------------------------------------------------------------------

$Credential = Get-Credential -Credential Administrator

# Enter-PSSession (New-PSSession -ComputerName 192.168.20.3 -Credential Administrator)

$PSSession = New-PSSession -ComputerName 192.168.20.3 -Credential Administrator
<#
$Credential = Get-Credential -Credential Administrator
$PSSession = New-PSSession -ComputerName 192.168.20.3 -Credential $Credential 
#>

Enter-PSSession -Id $PSSession.Id
Enter-PSSession -session $PSSession

Remove-PSSession -Id $PSSession.Id

New-PSSession -ComputerName 192.168.20.3 -Credential Administrator

Get-PSSession


Enter-PSSession -Id 3
Remove-PSSession -Id 5

Exit-PSSession

# Enter-PSSession -Id 2
# Remove-PSSession -Id 1