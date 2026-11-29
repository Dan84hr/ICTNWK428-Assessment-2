function Get-TopTenSystemErrorsLocal {
    # Define module paths
    # -----------------------------------------
    $LogDirectory = "C:\Powershell\Logs"
    $LogsFile = "TopTenSystemErrors.txt"
    $FullLogsPath = Join-Path $LogDirectory $LogsFile
    # -----------------------------------------

    # Check whether destination folder exists locally
    # -----------------------------------------
    if (Test-Path -LiteralPath $LogDirectory -PathType Container) {
        Write-Verbose "Logs directory already exists locally."
    }
    else {
        New-Item -Path $LogDirectory -ItemType Directory -Force |
            Out-Null
        Write-Verbose "Logs directory created locally."
    }
    # -----------------------------------------
    try{
        # Retrieve the last 10 system errors from Event Viewer
        # -----------------------------------------
        $systemErrors = Get-WinEvent `
            -FilterHashtable @{
                LogName = 'System'
                Level   = 2
            } `
            -ErrorAction Stop |
            Sort-Object TimeCreated -Descending |
            Select-Object -First 10 `
                TimeCreated,
                ProviderName,
                Id,
                LevelDisplayName,
                Message
        # Export results to local text file
        # -----------------------------------------
        $SystemErrors |
            Format-Table -Wrap -AutoSize |
            Out-String -Width 200 |
            Set-Content -Path $FullLogsPath -ErrorAction Stop

        Write-Host "System errors exported to $FullLogsPath" -ForegroundColor Green
    }
    catch {
        Write-Error "Unable to retrieve or export system errors. $($_.Exception.Message)"
    }
}

<#
function Get-TopTenSystemErrors{
# Execute function and export results to text file
Get-SystemErrors |
    Format-Table -Wrap -AutoSize |
    Out-String -Width 200 |
    Add-Content -Path "C:\Powershell\Logs\TopTenSystemErrors.txt"
}

#>

Get-TopTenSystemErrors



# ================================================================================
# ================================================================================



# Function - Get the to 10 system errors for a remote device usign remote PowerShell session
function Get-TopTenSystemErrorsRemote {
    param(
        [string]$TargetIPAddress = "localhost" # Possibly also use the loopback - IP: 127.0.0.1
    )
    # Initialise PSSession - set to null to help with errors
    $PSSession = $null

    # Validate target is localhost or a valid IPv4 address
    if ($TargetIPAddress -ne "localhost") {
        $IPAddressObject = $null
        if (
            -not [System.Net.IPAddress]::TryParse(
                $TargetIPAddress,
                [ref]$IPAddressObject
            ) -or
            $IPAddressObject.AddressFamily -ne
                [System.Net.Sockets.AddressFamily]::InterNetwork
        ) {
            Write-Host "Invalid target. Please provide a valid IPv4 address or localhost." `
                -ForegroundColor Red
            return
        }
    }
    # This could possibly use the function from module "Enter-RemoteConnection"
    # $PSSession = Enter-RemoteConnection $TargetIPAddress

    # For now configuring to create the PSSession here
    $Credential = Get-Credential -Credential Administrator

    # Try a remote PowerShell session
    try {
        $PSSession = New-PSSession -ComputerName $TargetIPAddress -Credential $Credential -ErrorAction Stop
        # Check to make sure the PSSession was established
        if (-not $PSSession) {
            Write-Host "Unable to establish remote session. Exiting function." `
                -ForegroundColor Red
            return
        }
        # Create and register the scheduled task on the target computer
        Invoke-Command -Session $PSSession -ScriptBlock {
            try {
                # Define local log paths
                # -----------------------------------------
                $LogDirectory = "C:\Powershell\Logs"
                $LogsFile = "TopTenSystemErrors.txt"
                $FullLogsPath = Join-Path $LogDirectory $LogsFile
                # -----------------------------------------

                # Check whether destination folder exists locally
                # -----------------------------------------
                if (Test-Path -LiteralPath $LogDirectory -PathType Container) {
                    Write-Verbose "Logs directory already exists locally."
                }
                else {
                    New-Item -Path $LogDirectory -ItemType Directory -Force |
                        Out-Null

                    Write-Verbose "Logs directory created locally."
                }
                # -----------------------------------------

                # Retrieve the last 10 system errors from Event Viewer
                # -----------------------------------------
                $SystemErrors = Get-WinEvent `
                        -FilterHashtable @{
                            LogName = 'System'
                            Level   = 2
                        } `
                        -ErrorAction Stop |
                        Sort-Object TimeCreated -Descending |
                        Select-Object -First 10 `
                            TimeCreated,
                            ProviderName,
                            Id,
                            LevelDisplayName,
                            Message

                if (-not $SystemErrors) {
                    Write-Warning "No system errors were found on $TargetIPAddress."
                    return
                }
                # Export results to local text file
                # -----------------------------------------
                $SystemErrors |
                    Format-Table -Wrap -AutoSize |
                    Out-String -Width 200 |
                    Set-Content -Path $FullLogsPath -ErrorAction Stop

                Write-Host "System errors exported to $FullLogsPath" -ForegroundColor Green
            }
            catch {
                Write-Error "Unable to retrieve or export system errors. $($_.Exception.Message)"
            }
        }
    }
    Catch {
        Write-Error "Unable to retrieve or export system errors. $($_.Exception.Message)"
    }
    finally {
    # Remove the remote PowerShell session
        if ($PSSession) {
            Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue
        }
    }
}


# Execute function using target computer IP address
Get-TopTenSystemErrors -TargetIPAddress "192.168.20.102"







function Get-SystemErrors {
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetIPAddress
    )

    # Retrieve the last 10 System errors from the remote computer
    # -----------------------------------------
    Invoke-Command -ComputerName $TargetIPAddress -ScriptBlock {

        Get-WinEvent `
            -FilterHashtable @{
                LogName = 'System'
                Level   = 2
            } `
            -ErrorAction Stop |
            Sort-Object TimeCreated -Descending |
            Select-Object -First 10 `
                TimeCreated,
                ProviderName,
                Id,
                LevelDisplayName,
                Message
    } -ErrorAction Stop
}





# ==============================================================================





# Function - Get the top ten system errors
function Get-TopTenSystemErrors {
    param(
        [string]$TargetIPAddress = "localhost"
    )



    try {
        # Retrieve the ten most recent system errors
        $SystemErrors = Get-WinEvent `
            -ComputerName $TargetIPAddress `
            -FilterHashtable @{
                LogName = 'System'
                Level = 2
            } `
            -MaxEvents 10 `
            -ErrorAction Stop

        # Select relevant event information
        $SystemErrors | Select-Object `
            TimeCreated,
            Id,
            ProviderName,
            LevelDisplayName,
            Message
    }
    catch {
        Write-Error "Unable to retrieve system errors from $TargetIPAddress. $($_.Exception.Message)"
    }
}


function Get-TopTenSystemErrors {
    param(
        [string]$TargetIPAddress = "localhost"
    )
    # Check whether the log directory exists
    $LogDirectory = "C:\Powershell\Logs"

    # Define module paths
    # -----------------------------------------
    $LogsPath = "C:\Powershell\Logs"
    $LogsFile = "TopTenSystemErrors.txt"
    $FullLogsPath = Join-Path $LogsPath $LogsFile
    # -----------------------------------------

    # Check whether the log file exists locally
    # -----------------------------------------
    if (-not (Test-Path -LiteralPath $FullLogsPath -PathType Leaf)) {
        Write-Verbose "TopTenSystemErrors file not found locally: $FullLogsPath"
        return
    }
    # -----------------------------------------

    # Check whether destination folder exists remotely
    # Create it if it doesn't
    # -----------------------------------------
    $LogsExists = Invoke-Command -Session $PSSession -ScriptBlock {
        param($LogsPath)
        if (Test-Path -LiteralPath $LogsPath -PathType Container) {
            return $true
        }
        New-Item -Path $LogsPath -ItemType Directory -Force |
            Out-Null
        return $false
    } -ArgumentList $LogsPath
    # -----------------------------------------

    if ($LogsExists) {
        Write-Verbose "Logs directory already exists on the remote computer."
    }
    else {
        Write-Verbose "Logs directory created on the remote computer."
    }
}






















function Get-SystemErrors {
    # Define module paths
    # -----------------------------------------
    $LogDirectory = "C:\Powershell\Logs"
    $LogsFile = "TopTenSystemErrors.txt"
    $FullLogsPath = Join-Path $LogDirectory $LogsFile
    # -----------------------------------------

    # Check whether destination folder exists locally
    # -----------------------------------------
    if (Test-Path -LiteralPath $LogDirectory -PathType Container) {
        Write-Verbose "Logs directory already exists locally."
    }
    else {
        New-Item -Path $LogDirectory -ItemType Directory -Force |
            Out-Null

        Write-Verbose "Logs directory created locally."
    }
    # -----------------------------------------

    # Retrieve the last 10 system errors from Event Viewer
    # -----------------------------------------
    $systemErrors = Get-WinEvent `
        -FilterHashtable @{
            LogName = 'System'
            Level   = 2
        } `
        -ErrorAction Stop |
        Sort-Object TimeCreated -Descending |
        Select-Object -First 10 `
            TimeCreated,
            ProviderName,
            Id,
            LevelDisplayName,
            Message
    # Return the results
    $systemErrors
}


function Get-TopTenSystemErrors{
# Execute function and export results to text file
Get-SystemErrors |
    Format-Table -Wrap -AutoSize |
    Out-String |
    Add-Content -Path "C:\Powershell\Logs\TopTenSystemErrors.txt"
}





#create-task
function Get-FailedLoggins{
    $startTimeOfScope = (get-date).AddHours(-24)
    $failedEvents = Get-WinEvent `
                -FilterHashtable `
                    @{ 
                        LogName = 'Security'
                        ID = 4625 
                        StartTime = $startTimeOfScope
                    }
   $failedEvents | Select-Object TimeCreated,
        @{Name="Username";Expression={$_.Properties[5].value}},
        @{Name="IPAddress";Expression={$_.Properties[19].value}},
        @{Name="FailureReason";Expression={$_.Properties[8].value}} | Format-Table -AutoSize


}
