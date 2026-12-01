


function Deploy-MickAndMacksDriveGPO {

    # Define configuration
    # -----------------------------------------
    $GPOName = "Map S: to - Mick And Macks Shared Drive"
    $LocalScript = "C:\Powershell\PSScripts\Map_SDrive_MickandMacks.ps1"

    # Import required modules
    # -----------------------------------------
    Import-Module GroupPolicy -ErrorAction Stop
    Import-Module ActiveDirectory -ErrorAction Stop

    # Get domain information
    # -----------------------------------------
    $Domain = Get-ADDomain
    $DomainDistName = $Domain.DistinguishedName
    $DomainName = $Domain.DNSRoot
    # Define HR OU
    $TargetOU = "OU=HR,$DomainDistName"
    #     $TargetOU = "OU=HR,$DomainDN"


    # Check HR OU exists
    # -----------------------------------------
    Get-ADOrganizationalUnit -Identity $TargetOU -ErrorAction Stop

    # Check mapping script exists
    # -----------------------------------------
    if (-not (Test-Path -LiteralPath $LocalScript)) {
        throw "Mapping script not found: $LocalScript"
    }

    # Create GPO if it doesn't exist
    # -----------------------------------------
    $GPO = Get-GPO -Name $GPOName -ErrorAction SilentlyContinue
    if (-not $GPO) {
        $GPO = New-GPO -Name $GPOName `
            -Comment "Maps mickandmacks_share to drive S"
    }

    # Link GPO to HR OU
    # -----------------------------------------
    # Check whether the GPO is already linked
    $ExistingLink = Get-GPInheritance -Target $TargetOU
    if ($ExistingLink.GpoLinks.DisplayName -notcontains $GPOName) {
        New-GPLink -Name $GPOName `
            -Target $TargetOU
    }

    # Configure GPO permissions
    # -----------------------------------------
    Set-GPPermission -Name $GPOName `
        -TargetName "Authenticated Users" `
        -TargetType Group `
        -PermissionLevel GpoApply

    # Define SYSVOL paths
    # -----------------------------------------
    $GPOGuid = "{$($GPO.Id)}"
    $GPOPath = "\\$DomainName\SYSVOL\$DomainName\Policies\$GPOGuid"
    $ScriptFolder = Join-Path $GPOPath "User\Scripts"
    $LogonFolder = Join-Path $ScriptFolder "Logon"

    # Create Logon directory
    # -----------------------------------------
    New-Item -Path $LogonFolder `
        -ItemType Directory -Force | Out-Null

    # Copy mapping script into SYSVOL
    # -----------------------------------------
    Copy-Item -Path $LocalScript `
        -Destination $LogonFolder `
        -Force

    # Configure PowerShell logon script
    # -----------------------------------------
    $PSIniPath = Join-Path $ScriptFolder "psscripts.ini"
    $PSIniContent = @"
[Logon]
0CmdLine=Map_SDrive_MickandMacks.ps1
0Parameters=
"@

    Set-Content -Path $PSIniPath `
        -Value $PSIniContent `
        -Encoding Unicode

    # Register Group Policy script extension
    # -----------------------------------------
    $GPOADPath = "CN=$GPOGuid,CN=Policies,CN=System,$DomainDistName"
    $ScriptCSE = "{42B5FAAE-6536-11D2-AE5A-0000F87571E3}"
    $ScriptTool = "{40B66650-4972-11D1-A7CA-0000F87571E3}"
    $GPOADObject = Get-ADObject -Identity $GPOADPath `
        -Properties gPCUserExtensionNames, versionNumber
    $Extension = "[$ScriptCSE$ScriptTool]"
    if ($GPOADObject.gPCUserExtensionNames -notlike "*$ScriptTool*") {
        $NewExtensions = $GPOADObject.gPCUserExtensionNames + $Extension
        Set-ADObject -Identity $GPOADPath `
            -Replace @{gPCUserExtensionNames = $NewExtensions}
    }

    # Update GPO version
    # -----------------------------------------
    $NewVersion = [int]$GPOADObject.versionNumber + 65536
    Set-ADObject -Identity $GPOADPath `
        -Replace @{versionNumber = $NewVersion}
    $GPTIniPath = Join-Path $GPOPath "gpt.ini"
    $GPTContent = Get-Content -Path $GPTIniPath
    $GPTContent = $GPTContent -replace `
        '^Version=.*$', "Version=$NewVersion"
    Set-Content -Path $GPTIniPath `
        -Value $GPTContent `
        -Encoding ASCII

    # Display deployment information
    # -----------------------------------------
    Write-Host "`nGPO deployment completed successfully." -ForegroundColor Green

    Write-Host "GPO Name: $GPOName"
    Write-Host "Target OU: $TargetOU"
    Write-Host "Script: $LocalScript"
    Write-Host "Network Drive: S:"
    Write-Host "Shared Folder: \\Server1\mickandmacks_share"
}










<#

Get-Module -ListAvailable GroupPolicy, ActiveDirectory
Import-Module GroupPolicy
Import-Module ActiveDirectory


# Define GPO name
$gpoName = "Map Mick And Macks Shared Drive"

# Get domain information
$Domain = Get-ADDomain
# Create GPO
New-GPO -Name $gpoName `
    -Comment "Maps the Mick and Macks shared folder to drive S"
# Link GPO to the required OU
New-GPLink -Name $gpoName `
    -Target "CN=Users,$((Get-ADDomain).DistinguishedName)"


#------------------------------------
Get-GPO -Name "Map Mick And Macks Shared Drive"
Get-GPInheritance -Target "CN=Users,$((Get-ADDomain).DistinguishedName)"

#>
function Deploy-MickAndMacksDriveGPO {

# Define GPO name
$gpoName = "Map Mick And Macks Shared Drive"

# Create GPO
New-GPO -Name $gpoName `
    -Comment "Maps the Mick and Macks shared folder to drive S"

# Link GPO to the required OU
New-GPLink -Name $gpoName `
    -Target "OU=HR,$((Get-ADDomain).DistinguishedName)"

}
<#
Change OU=HR to the appropriate OU if your domain users are located elsewhere.

Deploy the logon script
Copy the PowerShell script into your domain SYSVOL scripts directory:
\\YOURDOMAIN\SYSVOL\YOURDOMAIN\scripts\Map-MickAndMacksDrive.ps1

#---------------------------------------

Then configure the GPO:
1. Open gpmc.msc.
2. Find Map Mick And Macks Shared Drive.
3. Right-click and select Edit.
4. Navigate to:
   
   User Configuration → Policies → Windows Settings → Scripts (Logon/Logoff)
5. Open Logon.
6. Select PowerShell Scripts.
7. Click Add and select Map-MickAndMacksDrive.ps1.
8. Apply the changes.

#----------------------------------------------------------------------------

Test the mapping
On a domain-joined client computer:
gpupdate /force
#>





function Deploy-MickAndMacksDriveGPO {
    # Define configuration
    # -----------------------------------------
    $GPOName = "Map Mick And Macks Shared Drive"
    $Username = "Administrator"
    $LocalScript = "C:\Powershell\PSScripts\Map_SDrive_MickandMacks.ps1"

    # Import required modules
    # -----------------------------------------
    Import-Module GroupPolicy -ErrorAction Stop
    Import-Module ActiveDirectory -ErrorAction Stop

    # Get domain information
    # -----------------------------------------
    $Domain = Get-ADDomain -ErrorAction Stop
    $DomainDistName = $Domain.DistinguishedName
    $DomainName = $Domain.DNSRoot

    # Check mapping script exists
    # -----------------------------------------
    if (-not (Test-Path -LiteralPath $LocalScript)) {
        throw "Mapping script not found: $LocalScript"
    }

    # Create GPO if it doesn't exist
    # -----------------------------------------
    $GPO = Get-GPO -Name $GPOName -ErrorAction SilentlyContinue
    if (-not $GPO) {

        $GPO = New-GPO -Name $GPOName `
            -Comment "Maps mickandmacks_share to drive S"
    }

    # Link GPO to domain root
    # -----------------------------------------
    $ExistingLink = Get-GPInheritance `
        -Target $DomainDistName
    if ($ExistingLink.GpoLinks.DisplayName -notcontains $GPOName) {
        New-GPLink -Name $GPOName `
            -Target $DomainDistName
    }

    # Configure security filtering
    # -----------------------------------------
    # Remove default Authenticated Users
    Set-GPPermission -Name $GPOName `
        -TargetName "Authenticated Users" `
        -TargetType Group `
        -PermissionLevel None
    # Grant selected user permission
    Set-GPPermission -Name $GPOName `
        -TargetName $Username `
        -TargetType User `
        -PermissionLevel GpoApply

    # Define SYSVOL paths
    # -----------------------------------------
    $GPOGuid = "{$($GPO.Id)}"
    $GPOPath = "\\$DomainName\SYSVOL\$DomainName\Policies\$GPOGuid"
    $ScriptFolder = Join-Path $GPOPath "User\Scripts"
    $LogonFolder = Join-Path $ScriptFolder "Logon"
    # Create Logon directory
    New-Item -Path $LogonFolder `
        -ItemType Directory -Force | Out-Null

    # Copy PowerShell script to SYSVOL
    # -----------------------------------------
    Copy-Item -Path $LocalScript `
        -Destination $LogonFolder `
        -Force

    # Configure PowerShell logon script
    # -----------------------------------------
    $PSIniPath = Join-Path $ScriptFolder "psscripts.ini"
    $PSIniContent = @"
[Logon]
0CmdLine=Map_SDrive_MickandMacks.ps1
0Parameters=
"@

    Set-Content -Path $PSIniPath `
        -Value $PSIniContent `
        -Encoding Unicode

    # Register Group Policy script extension
    # -----------------------------------------
    $GPOADPath = "CN=$GPOGuid,CN=Policies,CN=System,$DomainDistName"
    $ScriptCSE = "{42B5FAAE-6536-11D2-AE5A-0000F87571E3}"
    $ScriptTool = "{40B66650-4972-11D1-A7CA-0000F87571E3}"
    $GPOADObject = Get-ADObject -Identity $GPOADPath `
        -Properties gPCUserExtensionNames, versionNumber
    $Extension = "[$ScriptCSE$ScriptTool]"

    if ($GPOADObject.gPCUserExtensionNames -notlike "*$ScriptTool*") {

        $NewExtensions = $GPOADObject.gPCUserExtensionNames + $Extension

        Set-ADObject -Identity $GPOADPath `
            -Replace @{gPCUserExtensionNames = $NewExtensions}
    }
    # Update GPO version
    # -----------------------------------------
    $NewVersion = [int]$GPOADObject.versionNumber + 65536
    Set-ADObject -Identity $GPOADPath `
        -Replace @{versionNumber = $NewVersion}
    $GPTIniPath = Join-Path $GPOPath "gpt.ini"
    $GPTContent = Get-Content -Path $GPTIniPath
    $GPTContent = $GPTContent -replace `
        '^Version=.*$', "Version=$NewVersion"
    Set-Content -Path $GPTIniPath `
        -Value $GPTContent `
        -Encoding ASCII

        # Display deployment information
    # -----------------------------------------
    Write-Host "`nGPO deployment completed." -ForegroundColor Green

    Write-Host "GPO Name: $GPOName"
    Write-Host "Domain: $DomainName"
    Write-Host "GPO Target: Domain Root"
    Write-Host "Security Filter: $Username"
    Write-Host "Script: $LocalScript"
    Write-Host "Network Drive: S:"
    Write-Host "Shared Folder: \\Server1\mickandmacks_share"

}




<#
# has been saved as - Map_SDrive_MickandMacks.ps1

# Map Mick and Macks Shared Network Drive
# -----------------------------------------

# Define shared folder and drive letter
$DriveLetter = "S"
$NetworkPath = "\\SERVER1\mickandmacks_share"
# $NetworkPath = "\\192.168.20.3\mickandmacks_share"

# Check whether the drive letter is already mapped
$ExistingDrive = Get-PSDrive -Name $DriveLetter -ErrorAction SilentlyContinue

if ($ExistingDrive) {

    # Remove existing mapping
    net use "${DriveLetter}:" /delete /y | Out-Null
}
# Map the shared network folder
New-PSDrive `
    -Name $DriveLetter `
    -PSProvider FileSystem `
    -Root $NetworkPath `
    -Persist `
    -ErrorAction Stop
Write-Host "Successfully mapped $NetworkPath to ${DriveLetter}:"

#>




# This is a more risk untested script to have PowerShell complete the whole task
function New-MickAndMacksSDriveGPO {
    # Define configuration
    # -----------------------------------------
    $GPOName = "Map Mick And Macks Shared Drive"
    $Username = "Administrator"
    $LocalScript = "C:\Powershell\PSScripts\Map_SDrive_MickAndMacks.ps1"
    $Target = "OU=HR"

    # Import required modules
    # -----------------------------------------
    Import-Module GroupPolicy -ErrorAction Stop
    Import-Module ActiveDirectory -ErrorAction Stop

    # Get domain information
    # -----------------------------------------
    $Domain = Get-ADDomain -ErrorAction Stop
    $DomainDistName = $Domain.DistinguishedName
    $DomainName = $Domain.DNSRoot

    # Check mapping script exists
    # -----------------------------------------
    if (-not (Test-Path -LiteralPath $LocalScript)) {
        throw "Mapping script not found: $LocalScript"
    }

    # Create GPO if it doesn't exist
    # -----------------------------------------
    $GPO = Get-GPO -Name $GPOName -ErrorAction SilentlyContinue
    if (-not $GPO) {

        $GPO = New-GPO -Name $GPOName `
            -Comment "Maps mickandmacks_share to drive S"
    }

    # Link GPO to HR OU
    # -----------------------------------------
    $TargetOU = "$Target,$DomainDistName"
    # Check whether the GPO is already linked
    $ExistingLink = Get-GPInheritance -Target $TargetOU
    if ($ExistingLink.GpoLinks.DisplayName -notcontains $GPOName) {
        New-GPLink -Name $GPOName `
            -Target $TargetOU
    }

    # Configure security filtering
    # -----------------------------------------
    # Allow authenticated users to read the GPO
    Set-GPPermission -Name $GPOName `
        -TargetName "Authenticated Users" `
        -TargetType Group `
        -PermissionLevel GpoRead
    # Grant selected user permission
    Set-GPPermission -Name $GPOName `
        -TargetName $Username `
        -TargetType User `
        -PermissionLevel GpoApply

    # Define SYSVOL paths
    # -----------------------------------------
    $GPOGuid = "{$($GPO.Id)}"
    $GPOPath = "\\$DomainName\SYSVOL\$DomainName\Policies\$GPOGuid"
    $ScriptFolder = Join-Path $GPOPath "User\Scripts"
    $LogonFolder = Join-Path $ScriptFolder "Logon"
    # Create Logon directory
    New-Item -Path $LogonFolder `
        -ItemType Directory -Force | Out-Null

    # Copy PowerShell script to SYSVOL
    # -----------------------------------------
    Copy-Item -Path $LocalScript `
        -Destination $LogonFolder `
        -Force

    # Configure PowerShell logon script
    # -----------------------------------------
    $PSIniPath = Join-Path $ScriptFolder "psscripts.ini"
    $PSIniContent = @"
[Logon]
0CmdLine=Map_SDrive_MickandMacks.ps1
0Parameters=
"@

    Set-Content -Path $PSIniPath `
        -Value $PSIniContent `
        -Encoding Unicode

    # Register Group Policy script extension
    # -----------------------------------------
    $GPOADPath = "CN=$GPOGuid,CN=Policies,CN=System,$DomainDistName"
    $ScriptCSE = "{42B5FAAE-6536-11D2-AE5A-0000F87571E3}"
    $ScriptTool = "{40B66650-4972-11D1-A7CA-0000F87571E3}"
    $GPOADObject = Get-ADObject -Identity $GPOADPath `
        -Properties gPCUserExtensionNames, versionNumber
    $Extension = "[$ScriptCSE$ScriptTool]"

    if ($GPOADObject.gPCUserExtensionNames -notlike "*$ScriptTool*") {

        $NewExtensions = $GPOADObject.gPCUserExtensionNames + $Extension

        Set-ADObject -Identity $GPOADPath `
            -Replace @{gPCUserExtensionNames = $NewExtensions}
    }
    # Update GPO version
    # -----------------------------------------
    $NewVersion = [int]$GPOADObject.versionNumber + 65536
    Set-ADObject -Identity $GPOADPath `
        -Replace @{versionNumber = $NewVersion}
    $GPTIniPath = Join-Path $GPOPath "gpt.ini"
    $GPTContent = Get-Content -Path $GPTIniPath
    $GPTContent = $GPTContent -replace `
        '^Version=.*$', "Version=$NewVersion"
    Set-Content -Path $GPTIniPath `
        -Value $GPTContent `
        -Encoding ASCII

        # Display deployment information
    # -----------------------------------------
    Write-Host "`nGPO deployment completed." -ForegroundColor Green

    Write-Host "GPO Name: $GPOName"
    Write-Host "Domain: $DomainName"
    Write-Host "GPO Target: Domain Root"
    Write-Host "Security Filter: $Username"
    Write-Host "Script: $LocalScript"
    Write-Host "Network Drive: S:"
    Write-Host "Shared Folder: \\Server1\mickandmacks_share"

}
