
# Function to write server logs, invoked from 
function Write-ServerLog {
    param(
        [Parameter(Mandatory)]
        [System.Management.Automation.Runspaces.PSSession]$PSSession,
        [Parameter(Mandatory)]
        [string]$Message
    )
    # Check folder paths and files then write the log entires to the serve
    # Testing Invoke session with not passing argumnet $Message - try using "$using:Message"
    Invoke-Command -Session $PSSession -ScriptBlock {
        try {
            # Define local log paths
            # Assessmetn requirement did not define a file path - "C:\Powershell\Logs\ServerActivityLog.txt" 
            # -----------------------------------------
            $LogDirectory = "C:\Powershell\Logs"
            $LogsFile = "ServerActivityLog.txt"
            $FullLogsPath = Join-Path $LogDirectory $LogsFile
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
            # Get the current date and time.
            $DateTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
            # Create the log entry.
            # Testing to not pass the variable but instead use "$using:Variable"
            $LogEntry = "$DateTime - $using:Message"
            # Write the entry to the log file.
            Add-Content -Path $FullLogsPath -Value $LogEntry
        }
        catch {
            Write-Error "Unable to write server log: $($_.Exception.Message)"
        }
    }
}
# Call with - Execute function using required variables: -PSSession $PSSession -Message
# Write-ServerLog -PSSession $PSSession -Message $Message


# Function - Test functio to use "ExecuteOnServer.psm1" and the record this with Function "Write-ServerLog" 
function Test-ServerLog {
    param(
        [Parameter(Mandatory)]
        [string]$ServerIP
    )
    # Import required modules
    Import-Module "C:\Powershell\PSModules\ExecuteOnServer\ExecuteOnServer.psm1" -Force
    Import-Module "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" -Force
 
    # Get the client computer name BEFORE connecting
    $ClientName = (Get-CimInstance -ClassName Win32_ComputerSystem).Name
    try {
        # Connect to the server - This will return a PSSession
        $PSSession = connect-to-computer -ServerIP $ServerIP
        # invoke command to get device name from remote connection device
        $RemoteDeviceName = Invoke-Command -Session $PSSession -ScriptBlock {
            (Get-CimInstance -ClassName Win32_ComputerSystem).Name
        }
        # build the message
        $message = "The Client: $ClientName has connect to the target device: $RemoteDeviceName" 
        write-host $message
        # Use Server log function to record the activity on the server
        Write-ServerLog -PSSession $PSSession -Message $Message -ErrorAction stop
        # Confirmation logs are completed
        Write-Host "Server Logs have been recorded" -ForegroundColor Green
    }
    catch {
        Write-Host "An error occurred: $($_.Exception.Message)" -ForegroundColor Red
    }
    finally {
        # Close the remote session if one was established
        if ($PSSession) {
            Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue
        }
    }
}
# Call with - Execute function using target Server IP address
# Test-ServerLog -ServerIP "192.168.20.3"




<#
function connect-to-computer{
	param(
        [Parameter(Mandatory)]
		[string]$ServerIP
	)	
	# $ServerIP = Read-Host "Enter the Server IP address (e.g., 192.168.115.165)"

	Write-Host "Starting local WinRM service"
	Enable-PSRemoting -Force -SkipNetworkProfileCheck | Out-Null
	Start-Service WinRM -ErrorAction SilentlyContinue

	Set-Item WSMan:\localhost\Client\TrustedHosts -Value $ServerIP -Force
	Set-NetFirewallProfile -Profile Domain,Public,Private -Enabled False

	Write-Host "=== CONNECTING TO SERVER ===" -ForegroundColor Cyan

	$cred = Get-Credential -Message "Enter the Server Administrator credentials ($ServerIP)"
	$session = New-PSSession -ComputerName $ServerIP -Credential $cred

	Enter-PSSession -Session $session
}
Export-ModuleMember -Function @('connect-to-computer')
#>




## ==========================================================
## ==========================================================
## ==========================================================




# Function 1 - Record Server logs
function Write-ServerLog {
    param (
        [Parameter(Mandatory)]
        [string]$Message
    )
     $LogFile = "C:\Logs\ServerActivityLog.txt"
    # Get the current date and time.
    $DateTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    # Create the log entry.
    $LogEntry = "$DateTime - `"$Message`""
    # Write the entry to the log file.
    Add-Content -Path $LogFile -Value $LogEntry
}




function Write-ServerLog {
    param (
        [Parameter(Mandatory)]
        [string]$Message
    )
    try {
        # Define local log paths
        # Assessmetn requirement is for this path = C:\myLogs\toptenerrors.txt 
        # -----------------------------------------
        $LogDirectory = "C:\Powershell\Logs"
        $LogsFile = "toptenerrors.txt"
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
        # Get the current date and time.
        $DateTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        # Create the log entry.
        $LogEntry = "$DateTime - $Message"
        # Write the entry to the log file.
        Add-Content -Path $FullLogsPath -Value $LogEntry
    }
}


$ModulePath = "C:\Powershell\PSModules\SystemAdmin"
New-Item -Path "$ModulePath" -ItemType Directory -Force | Out-Null
$LogsPath = "C:\Powershell\Logs"
New-Item -Path "$LogsPath" -ItemType Directory -Force | Out-Null
<#
New-Item 
    -Path "$ModulePath" `
    -ItemType Directory `
    -Force | Out-Null

$LogPath = "C:\Powershell\PSLogs"
New-Item `
    -Path "$ModulePath" `
    -ItemType Directory `
    -Force | Out-Null
#>


function Write-Errors-To-log{
    param(
        [string]$errorMessage
    )
    $logFileName = "logs.txt"
    $timestamp = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
    Add-Content -Path $logFileName -Value "[$($timestamp)] - $($errorMessage)" 
}

## ==========================================================

function Write-ServerLog {
    param (
        [Parameter(Mandatory)]
        [string]$Message
    )
    $LogFile = "C:\Powershell\Logs\ServerActivityLog.txt"
    # Get the current date and time.
    $DateTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    # Create the log entry.
    $LogEntry = "$DateTime - `"$Message`""
    # Write the entry to the log file.
    Add-Content -Path $LogFile -Value $LogEntry
}

## ----------------------------------------------


.\ExecuteOnServer.ps1 -ComputerName "ServerName" -ScriptBlock {
    function Write-ServerLog {
        param (
            [Parameter(Mandatory)]
            [string]$Message
        )

        $LogFile = "C:\Temp\ServerActivity.log"
        $DateTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        $LogEntry = "$DateTime - `"$Message`""

        Add-Content -Path $LogFile -Value $LogEntry
    }

    function Test-ServerConnection {
        Write-ServerLog -Message "Test function executed on server"
        return "Server connection and logging successful."
    }

    Test-ServerConnection
}