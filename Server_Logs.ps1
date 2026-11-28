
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

    $LogFile = "C:\Logs\ServerActivityLog.txt"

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