
# Function to create a new computer object in Active Directory
# Running from the server (Domain Controller) and invoking commands on the client

function New-ADComputerObjectFromServer {
    param(
        [System.Management.Automation.Runspaces.PSSession]$PSSession,
        [Parameter(Mandatory = $true)]
        [string]$ClientIPAddress,
        [string]$ComputerOU = "CN=Computers"
        # default OU(CN) for computer location, if not specify an OU when calling
    )

    # Establish PSSession to the client
    # -----------------------------------------------------
    # Check whether a valid PSSession was supplied
    if (
        -not $PSSession -or
        $PSSession.State -ne "Opened" -or
        $PSSession.ComputerName -ne $ClientIPAddress
    ) {
        # Search for an existing session to the correct client IP address = $ClientIPAddress
        $PSSession = Get-PSSession | Where-Object {
            $_.ComputerName -eq $ClientIPAddress -and
            $_.State -eq "Opened"
        } | Select-Object -First 1
        # Create a new session if one does not already exist
        if (-not $PSSession) {
            $PSSession = New-PSSession `
                -ComputerName $ClientIPAddress `
                -Credential (Get-Credential -Credential Administrator) `
                -ErrorAction Stop
        }
    }
    # -----------------------------------------------------

    # Create computer object in Active Directory (locally, on the server)
    # -----------------------------------------------------
    # Get the domain distinguished name, from the DC server (local)
    $DomainDistinguishedName = (Get-ADDomain).DistinguishedName
    # Build the computer object's distinguished name
    $ComputerPath = "$ComputerOU,$DomainDistinguishedName"

    # Retrieve (PSSession) the computer name from the client, store as a veriable
    $ComputerName = Invoke-Command -Session $PSSession -ScriptBlock {
        (Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop).Name
    }
    # Check that the computer name was successfully retrieved (not null or WhiteSpace)
    if ([string]::IsNullOrWhiteSpace($ComputerName)) {
        Write-Host "Unable to retrieve the client computer name." -ForegroundColor Red
        Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue
        return
    }

    # Create computer object in Active Directory, using verable obtianed above
    New-ADComputer `
        -Name $ComputerName `
        -Path $ComputerPath `
        -ErrorAction Stop
        # -SamAccountName $ComputerName `
        # -----------------------------------------------------

    # Add the device to the Domaim (current DC server Domain)
    # -----------------------------------------------------        
    # Retrieve domain information (Locally, from server)
    $DomainName = (Get-ADDomain).DNSRoot
    # Workstation (target device) Admin creds
    # $WSCredential = Get-Credential -Credential Administrator
    $DomainCredential = Get-Credential `
        -UserName "$((Get-ADDomain).NetBIOSName)\Administrator"
        # Add the device to the Domain ( Remote PSSession to client)
 
    # Add the device to the domain (remote PSSession to client)
    Invoke-Command -Session $PSSession -ScriptBlock {
        param(
            [string]$DomainName,
            [System.Management.Automation.PSCredential]$DomainCredential
        )
        Add-Computer `
            -DomainName $DomainName `
            -Credential $DomainCredential `
            -ErrorAction Stop `
            -Restart
    } -ArgumentList $DomainName, $DomainCredential -ErrorAction Stop

    # Remove the old PowerShell session
    Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue
    # -----------------------------------------------------

    # Wait for the client to restart and become available
    # Test to confirm the client as retarted
    # -----------------------------------------------------
    $Timeout = 300 # 5 minutes
    $Timer = [System.Diagnostics.Stopwatch]::StartNew()
    $ClientOnline = $false
    do {
        Start-Sleep -Seconds 20
        # Check whether the client is responding to PowerShell Remoting
        try {
            $ClientOnline = Test-WSMan `
                -ComputerName $ClientIPAddress `
                -ErrorAction Stop
            if ($ClientOnline) {
                Write-Host "Client has restarted and WinRM is responding!" -ForegroundColor Green
                break
            }
        }
        catch {
            $ClientOnline = $false
        }
        Write-Host "Client is still restarting..." -ForegroundColor Yellow
    } while ($Timer.Elapsed.TotalSeconds -lt $Timeout)
    $Timer.Stop()
    # Check whether the client has returned online
    if (-not $ClientOnline) {
        Write-Host "Client did not become available within 5 minutes." -ForegroundColor Red
        return
    }
    # -----------------------------------------------------
# END - of function 
}






# ===============================================================================
<#




# Function to create a new computer object in Active Directory
# Running from the server (Domain Controller) and invoking commands on the client

function New-ADComputerObjectFromServer {
    param(
        [System.Management.Automation.Runspaces.PSSession]$PSSession,
        [string]$TargetIPAddress,
        [string]$ComputerName,
        [string]$SamAccountName,
        [string]$ComputerOU = "CN=Computers"
    )
    # Establish PSSession to the client
    # Check whether an existing session is available
    $PSSession = Get-PSSession | Where-Object {
        $_.ComputerName -eq $TargetIPAddress -and
        $_.State -eq "Opened"
    } | Select-Object -First 1
    # Create a new session if one does not already exist
    if (-not $PSSession) {
        $PSSession = New-PSSession `
            -ComputerName $TargetIPAddress `
            -Credential (Get-Credential -Credential Administrator) `
            -ErrorAction Stop
    }
    # Create computer object in Active Directory (locally)
    # Get the domain distinguished name
    $DomainDistinguishedName = (Get-ADDomain).DistinguishedName
    # Build the computer object's distinguished name
    $ComputerPath = "$ComputerOU,$DomainDistinguishedName"
    # Create the computer object
    New-ADComputer `
        -Name $ComputerName `
        -SamAccountName $SamAccountName `
        -Path $ComputerPath `
        -ErrorAction Stop

    # Retrieve domain information (locally)
    $DomainName = (Get-ADDomain).DNSRoot
    # Join remote client to the domain
    # Retrieve domain administrator credentials
    $WSCredential = Get-Credential -Credential Administrator
    # Execute domain join on the client
    Invoke-Command -Session $PSSession -ScriptBlock {
        param(
            $DomainName,
            $WSCredential
        )
        Add-Computer `
            -DomainName $DomainName `
            -Credential $WSCredential `
            -ErrorAction Stop `
            -Restart
    } -ArgumentList $DomainName, $WSCredential
}



#>