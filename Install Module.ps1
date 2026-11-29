
# Function to copy the System Admin module to the server, from a client
function Install-SystemAdminModule {
    param(
        [Parameter(Mandatory)]
        [System.Management.Automation.Runspaces.PSSession]$PSSession
    )
    # Define module folder paths and file names 
    # -----------------------------------------
    $ModulePath = "C:\Powershell\PSModules\SystemAdmin"
    $ModuleFile = "system_admin.psm1"
    $ClientModulePath = Join-Path $ModulePath $ModuleFile
    $ServerModulePath = Join-Path $ModulePath $ModuleFile
    # -----------------------------------------

    # Check module exists on the client
    # if the client doesn't have the module, then stop
    # Unsure if this is needed as its run from itself, but file path could be  wrong
    # -----------------------------------------
    if (-not (Test-Path -LiteralPath $ClientModulePath)) {
        Write-Host "Module file not found on client: $ClientModulePath" `
            -ForegroundColor Red
        return
    }
    # -----------------------------------------
<#
    Do I want to do this? or do I want to force a new copy for updated versions
    Later checks are maybe $ModuleFile to tbe a passed variable that has version names 
    Module version name may be used throughout the code
 #>
    # Check module exists on the server
    # if the module already exists, stop
    # -----------------------------------------
    $ServerModuleExists = Invoke-Command -Session $PSSession -ScriptBlock {
        param($ServerModulePath)
        Test-Path -LiteralPath $ServerModulePath
    } -ArgumentList $ServerModulePath
    if ($ServerModuleExists) {
        return
    }
    # -----------------------------------------

    # Create destination folder on the server
    # -----------------------------------------
    Invoke-Command -Session $PSSession -ScriptBlock {
        param($ModulePath)
        New-Item -Path $ModulePath -ItemType Directory -Force | Out-Null
    } -ArgumentList $ModulePath
    # -----------------------------------------

    # Copy module from client to server
    # -----------------------------------------
    Copy-Item -Path $ClientModulePath -Destination $ServerModulePath -ToSession $PSSession #-Force

    $ServerModuleCheck = Invoke-Command -Session $PSSession -ScriptBlock {
        param($ServerModulePath)
        Test-Path -LiteralPath $ServerModulePath
    } -ArgumentList $ServerModulePath
    if (-not $ServerModuleCheck) {
        Write-Host "System Aadmin Module was not copied to the server." `
            -ForegroundColor Red
        return
    }
}


# ======================================================
# Older version with more notes
# ======================================================


# Function to copy the System Admin module to the server, from a client
function Install-SystemAdminModule {
    param(
        [Parameter(Mandatory)]
        [System.Management.Automation.Runspaces.PSSession]$PSSession
    )
    # Define module paths
    # -----------------------------------------
    $ModulePath = "C:\Powershell\PSModules\SystemAdmin"
    $ModuleFile = "system_admin.psm1"
    $ClientModulePath = Join-Path $ModulePath $ModuleFile
    $ServerModulePath = Join-Path $ModulePath $ModuleFile
    # -----------------------------------------

    # Check module exists on the client
    # if the client doesn't have the module, then stop
    # Unsure if this is needed as its run from itself, but file path could be  wrong
    # -----------------------------------------
    if (-not (Test-Path -LiteralPath $ClientModulePath)) {
        Write-Host "Module file not found on client: $ClientModulePath" `
            -ForegroundColor Red
        return
    }
    # -----------------------------------------
<#
    Do I want to do this? or do I want to force a new copy for updated versions
    Later checks are maybe $ModuleFile to tbe a passed variable that has version names 
    Module version name may be used throughout the code
 #>
    # Check module exists on the server
    # if the module already exists, stop
    # -----------------------------------------
    $ServerModuleExists = Invoke-Command -Session $PSSession -ScriptBlock {
        param($ServerModulePath)
        Test-Path -LiteralPath $ServerModulePath
    } -ArgumentList $ServerModulePath
    if ($ServerModuleExists) {
        return
    }
    # -----------------------------------------

    # Create destination folder on the server
    # -----------------------------------------
    Invoke-Command -Session $PSSession -ScriptBlock {
        param($ModulePath)
        New-Item -Path $ModulePath -ItemType Directory -Force | Out-Null

    } -ArgumentList $ModulePath
    # -----------------------------------------

    # Copy module from client to server
    # Not using #-force, as check for file already completed. possible look a this later. maybe version control
    # -----------------------------------------
    Copy-Item -Path $ClientModulePath -Destination $ServerModulePath -ToSession $PSSession #-Force

    $ServerModuleCheck = Invoke-Command -Session $PSSession -ScriptBlock {
        param($ServerModulePath)
        Test-Path -LiteralPath $ServerModulePath
    } -ArgumentList $ServerModulePath
    if (-not $ServerModuleCheck) {
        Write-Host "System Aadmin Module was not copied to the server." `
            -ForegroundColor Red
        return
    }
<#
    # Look at importing moduels later, thsi is just copy module

    # Import modules on the server
    # -----------------------------------------
    Invoke-Command -Session $PSSession -ScriptBlock {
        param($ServerModulePath)
        try {
            Import-Module ActiveDirectory -ErrorAction Stop
            Import-Module $ServerModulePath -Force -ErrorAction Stop
            Write-Host "Active Directory and System Admin modules imported successfully." `
                -ForegroundColor Green
        }
        catch {
            Write-Host "Failed to import modules: $($_.Exception.Message)" `
                -ForegroundColor Red
        }

    } -ArgumentList $ServerModulePath
    # -----------------------------------------
#>
}

# ======================================================# ======================================================



# Function to copy the System Admin module to the server, from a client
function Install-SystemAdminModule {
    param(
        [Parameter(Mandatory)]
        [System.Management.Automation.Runspaces.PSSession]$PSSession
    )
    # Define module paths
    # -----------------------------------------
    $ModulePath = "C:\Powershell\PSModules\SystemAdmin"
    $ModuleFile = "system_admin.psm1"
    $ClientModulePath = Join-Path $ModulePath $ModuleFile
    $ServerModulePath = Join-Path $ModulePath $ModuleFile
    # -----------------------------------------

    # Check module exists on the client
    # if the client doesn't have the module, then stop
    # Unsure if this is needed as its run from itself, but file path could be  wrong
    # -----------------------------------------
    if (-not (Test-Path -LiteralPath $ClientModulePath)) {
        Write-Host "Module file not found on client: $ClientModulePath" `
            -ForegroundColor Red
        return
    }
    # -----------------------------------------
<#
    Do I want to do this? or do I want to force a new copy for updated versions
    Later checks are maybe $ModuleFile to tbe a passed variable that has version names 
    Module version name may be used throughout the code
 #>
    # Check module exists on the server
    # if the module already exists, stop
    # -----------------------------------------
    $ServerModuleExists = Invoke-Command -Session $PSSession -ScriptBlock {
        param($ServerModulePath)
        Test-Path -LiteralPath $ServerModulePath
    } -ArgumentList $ServerModulePath
    if ($ServerModuleExists) {
        return
    }
    # -----------------------------------------

    # Create destination folder on the server
    # -----------------------------------------
    Invoke-Command -Session $PSSession -ScriptBlock {
        param($ModulePath)
        New-Item -Path $ModulePath -ItemType Directory -Force | Out-Null
<#
        New-Item `
            -Path $ModulePath `
            -ItemType Directory `
            -Force | Out-Null
#>
    } -ArgumentList $ModulePath
    # -----------------------------------------

    # Copy module from client to server
    # -----------------------------------------
    Copy-Item -Path $ClientModulePath -Destination $ServerModulePath -ToSession $PSSession -Force

    # Import modules on the server
    # -----------------------------------------
    Invoke-Command -Session $PSSession -ScriptBlock {
        param($ServerModulePath)
        try {
            Import-Module ActiveDirectory -ErrorAction Stop
            Import-Module $ServerModulePath -Force -ErrorAction Stop
            Write-Host "Active Directory and System Admin modules imported successfully." `
                -ForegroundColor Green
        }
        catch {
            Write-Host "Failed to import modules: $($_.Exception.Message)" `
                -ForegroundColor Red
        }
    } -ArgumentList $ServerModulePath
    # -----------------------------------------
}




function Install-SystemAdminModule {
    param(
        [Parameter(Mandatory)]
        [System.Management.Automation.Runspaces.PSSession]$PSSession
    )
    # Define module paths
    # -----------------------------------------
    $ModulePath = "C:\Powershell\PSModules\SystemAdmin"
    $ModuleFile = "system_admin.psm1"
    $ClientModulePath = Join-Path $ModulePath $ModuleFile
    $ServerModulePath = Join-Path $ModulePath $ModuleFile
    # -----------------------------------------

    # Check module exists on the client
    # if the client doesn't have the module, then stop
    # Unsure if this is needed as its run from itself, but file path could be  wrong
    # -----------------------------------------
    if (-not (Test-Path -LiteralPath $ClientModulePath)) {
        Write-Host "Module file not found on client: $ClientModulePath" `
            -ForegroundColor Red
        return
    }
    # -----------------------------------------
<#
    Do I want to do this? or do I want to force a new copy for updated versions
    Later checks are maybe $ModuleFile to tbe a passed variable that has version names 
    Module version name may be used throughout the code
 #>
    # Check module exists on the server
    # if the module already exists, stop
    # -----------------------------------------
    $ServerModuleExists = Invoke-Command -Session $PSSession -ScriptBlock {
        param($ServerModulePath)
        Test-Path -LiteralPath $ServerModulePath
    } -ArgumentList $ServerModulePath
    if ($ServerModuleExists) {
        return
    }
    # -----------------------------------------

    # Create destination folder on the server
    # -----------------------------------------
    Invoke-Command -Session $PSSession -ScriptBlock {
        param($ModulePath)
        New-Item -Path $ModulePath -ItemType Directory -Force | Out-Null
    } -ArgumentList $ModulePath
    # -----------------------------------------

    # Copy module from client to server
    # -----------------------------------------
    Copy-Item -Path $ClientModulePath -Destination $ServerModulePath -ToSession $PSSession -Force

    # Import modules on the server
    # -----------------------------------------
    Invoke-Command -Session $PSSession -ScriptBlock {
        param($ServerModulePath)
        try {
            Import-Module ActiveDirectory -ErrorAction Stop
            Import-Module $ServerModulePath -Force -ErrorAction Stop
            Write-Host "Active Directory and System Admin modules imported successfully." `
                -ForegroundColor Green
        }
        catch {
            Write-Host "Failed to import modules: $($_.Exception.Message)" `
                -ForegroundColor Red
        }
    } -ArgumentList $ServerModulePath
    # -----------------------------------------
}



<#
    New-Item `
    -Path "C:\Powershell\PSModules\SystemAdmin" `
    -ItemType Directory `
    -Force | Out-Null

    $ModulePath = "C:\Powershell\PSModules\SystemAdmin"
    New-Item -Path "$ModulePath" -ItemType Directory -Force | Out-Null
#>

<#
# Create destination folder on the server
# Then move modile to the folder path on the
Invoke-Command -Session $PSSession -ScriptBlock {
    $ModulePath = "C:\Powershell\PSModules\SystemAdmin"
    New-Item -Path "$ModulePath" -ItemType Directory -Force | Out-Null
}
# Copy module from client to server
Copy-Item `
    -Path "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" `
    -Destination "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" `
    -ToSession $PSSession `
    -Force

# Import module on the server
Invoke-Command -Session $PSSession -ScriptBlock {
    Import-Module ActiveDirectory
    Import-Module "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" -Force
}
#>
<#
# This is invoked but would be used in already invoked sessions
function Test-RemoteFile {
    param(
        [Parameter(Mandatory)]
        [System.Management.Automation.Runspaces.PSSession]$PSSession,
        [Parameter(Mandatory)]
        [string]$FilePath
    )
    $FileExists = Invoke-Command -Session $PSSession -ScriptBlock {
        param($FilePath)
        Test-Path -LiteralPath $FilePath -PathType Leaf
    } -ArgumentList $FilePath
    return [bool]$FileExists
}
#>