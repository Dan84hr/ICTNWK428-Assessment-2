
# Function - Deploy disk cleanUp Task - for remote device (remote PowerShell session0, default to local host
function New-DiskCleanupTask {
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
        # Invoke-Command -ComputerName $TargetIPAddress -ScriptBlock {

            # Scheduled task action - Execute Disk Cleanup
            $actionToBePerformed = New-ScheduledTaskAction `
                -Execute "cleanmgr.exe" `
                -Argument "/sagerun:1"
            # Schedule task to run every day at 6:00 AM
            $taskTrigger = New-ScheduledTaskTrigger `
                -Daily -At "6:00AM"
            # Run task using SYSTEM account with highest privileges
            $taskPrincipal = New-ScheduledTaskPrincipal `
                -UserId "SYSTEM" `
                -RunLevel Highest
            # Create the scheduled task
            $task = New-ScheduledTask `
                -Action $actionToBePerformed `
                -Trigger $taskTrigger `
                -Principal $taskPrincipal
            # Register the scheduled task
            Register-ScheduledTask `
                -TaskName "Daily Disk Cleanup" `
                -InputObject $task `
                -Force `
                -ErrorAction Stop
            Write-Host "Disk Cleanup task successfully registered on $env:COMPUTERNAME" `
                -ForegroundColor Green
        } -ErrorAction Stop
    }
    catch {
        Write-Host "Error creating or registering Disk Cleanup task: $($_.Exception.Message)" `
            -ForegroundColor Red
    }
    finally {
        # Close Remote PowerShell Session
        if ($PSSession) {
            Remove-PSSession -Session $PSSession -ErrorAction SilentlyContinue
            Write-Verbose "Remote PowerShell session closed."
        }
    }
}









# Function - Create and register a daily Disk Cleanup scheduled task
function New-DiskCleanupTask {
    param(
        [string]$TargetIPAddress = "localhost" # Possibly also use the loopback - IP: 127.0.0.1
    )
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
        # Create and register the scheduled task on the target computer
    Invoke-Command -ComputerName $TargetIPAddress -ScriptBlock {
        # Scheduled task action - Execute Disk Cleanup
        $actionToBePerformed = New-ScheduledTaskAction `
            -Execute "cleanmgr.exe" `
            -Argument "/sagerun:1"
        # Schedule task to run every day at 6:00 AM
        $taskTrigger = New-ScheduledTaskTrigger `
            -Daily -At "6:00AM"
        # Run task using SYSTEM account with highest privileges
        $taskPrincipal = New-ScheduledTaskPrincipal `
            -UserId "SYSTEM" `
            -RunLevel Highest
        # Create the scheduled task
        $task = New-ScheduledTask `
            -Action $actionToBePerformed `
            -Trigger $taskTrigger `
            -Principal $taskPrincipal
        # Register the scheduled task
        Register-ScheduledTask -TaskName "Daily Disk Cleanup" -InputObject $task

        Write-Host "Disk Cleanup task successfully registered on $env:COMPUTERNAME" `
            -ForegroundColor Green
    }
}









function New-DiskCleanupTask {
    param(
        [string]$TargetIPAddress = "localhost"
    )
    # Create and register the scheduled task on the target computer
    Invoke-Command -ComputerName $TargetIPAddress -ScriptBlock {
        # Scheduled task action - Execute Disk Cleanup
        $actionToBePerformed = New-ScheduledTaskAction `
            -Execute "cleanmgr.exe" `
            -Argument "/sagerun:1"
        # Schedule task to run every day at 6:00 AM
        $taskTrigger = New-ScheduledTaskTrigger `
            -Daily -At "6:00AM"
        # Run task using SYSTEM account with highest privileges
        $taskPrincipal = New-ScheduledTaskPrincipal `
            -UserId "SYSTEM" `
            -RunLevel Highest
        # Create the scheduled task
        $task = New-ScheduledTask `
            -Action $actionToBePerformed `
            -Trigger $taskTrigger `
            -Principal $taskPrincipal
        # Register the scheduled task
        Register-ScheduledTask -TaskName "Daily Disk Cleanup" -InputObject $task

        Write-Host "Disk Cleanup task successfully registered on $env:COMPUTERNAME" `
            -ForegroundColor Green
    }
}


###
<#
8.	Create a function to schedule and register a disk cleanup task to run everyday at 6am. 
This function needs to accept an IP Address of a target computer. 
If no IP Address is passed as a parameter, localhost should be used.
#>




function create-task{

    $actionToBePerformed = New-ScheduledTaskAction `
    -Execute "powershell.exe" `
    -Argument "-executionPolicy ByPass -File C:\sourceDirectory\taskToRun.ps1"

    $taskTrigger = New-ScheduledTaskTrigger `
        -Daily -At 8:16PM

    $taskPricipal = New-ScheduledTaskPrincipal `
        -UserId "SYSTEM" -RunLevel Highest

    $task = New-ScheduledTask `
        -Action $actionToBePerformed `
        -Trigger $taskTrigger `
        -Principal $taskPricipal

    Register-ScheduledTask -TaskName "Backup Files" -InputObject $task

}