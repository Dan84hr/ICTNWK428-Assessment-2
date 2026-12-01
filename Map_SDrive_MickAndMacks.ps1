# Map_SDrive_MickandMacks.ps1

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
# Create persistent network drive mapping
net use "${DriveLetter}:" $NetworkPath /persistent:yes


# -----------------------------------------
<#
# Map the shared network folder
New-PSDrive `
    -Name $DriveLetter `
    -PSProvider FileSystem `
    -Root $NetworkPath `
    -Persist `
    -ErrorAction Stop
#Write-Host "Successfully mapped $NetworkPath to ${DriveLetter}:"
#>


