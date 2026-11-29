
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
    # -----------------------------------------------------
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
    # -----------------------------------------------------

    # Create computer object in Active Directory (locally)
    # -----------------------------------------------------
    # Get the domain distinguished name
    $DomainDistinguishedName = (Get-ADDomain).DistinguishedName
    # Build the computer object's distinguished name
    $ComputerPath = "$ComputerOU,$DomainDistinguishedName"
    # -----------------------------------------------------

    # Create the computer object
    # -----------------------------------------------------
    New-ADComputer `
        -Name $ComputerName `
        -SamAccountName $SamAccountName `
        -Path $ComputerPath `
        -ErrorAction Stop
    # -----------------------------------------------------

    # Retrieve domain information (locally)
    # -----------------------------------------------------
    $DomainName = (Get-ADDomain).DNSRoot
    # -----------------------------------------------------

    # Add the device to the Domaim (current DC server Domain)
    # -----------------------------------------------------
    # Workstation (target device) Admin creds
    $WSCredential = Get-Credential -Credential Administrator
    # Add the device to the Domain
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
    # -----------------------------------------------------
}
