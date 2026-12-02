<# ------------------------------------------------------------
# ICTNWK428 Create scripts for networking - Assessment 2 - Operating System Information Configuration
# File: system_admin.psm1
# Purpose: Complete server tasks
# Author: Daniel McHendrie
# Date: 1/12/2026

# Version 1-10.1.1.0.24
# IPv4: 10.1.1.0/24
-----------------------
### Helpfull commands ###
Use with: Import-Module "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" -Force
Check functiosn and supporting documents
------------------------------------------------------------#>

<#  Errrors:
- Currently the DHCP is deploying and working, all check pointing to wards this being 
- Issues with the testing as the VM servers are not using 10.1.1.0/24 
- TS issue - Changing server and client IPv4 addresses to the DHCP network
#>
#------------------------------------------------------------------------------------------
<# Function list:
    - Write-ServerLog
    - Test-ServerLog 
    - Install-DomainController
    - Enter-RemoteConnection
    - New-ADOU
    - New-ADUserAccount
    - New-ADOUFromCSV
    - New-ADUserFromCSV
    - New-ADComputerObjectFromServer
    - New-DhcpService
    - Get-TopTenSystemErrorsRemote
    - New-DiskCleanupTask
    - New-MickAndMacksSDriveGPO

    - Add-SystemAdminModule
#>
#================================================================================================
<# Supporting Documents:
    - adusers.csv
    - ExecuteOnServer.psm1
        Import-Module "C:\Powershell\PSModules\ExecuteOnServer\ExecuteOnServer.psm1"
    - Map_SDrive_MickandMacks.ps1
#>
#==========================================================================
# set up and then copy modlue and import

Import-Module "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" -Force

#==========================================================================
# Function 1 - Write-ServerLog
#------------------------------

Call with: Execute function using required variables: -PSSession $PSSession -Message $Message

Write-ServerLog -PSSession $PSSession -Message $Message

#==========================================================================
# Function 2 - Test-ServerLog
#------------------------------

Call with: Execute function using target Server IPv4, TargetIPAddres

Test-ServerLog -ServerIP "10.1.1.3"

#Username: Administrator
#Password: Password1

#==========================================================================
# Function 3 - Promote Domian controller 
# dmmicksandmacks.local
#------------------------------

Call with: Execute function(s), no variables required

New-DomainController

Set-DNSConfig

# Username: Administrator
# Password: Password1

#==========================================================================
# Function 4 - Enter-RemoteConnection 
# Test Remote Connection to target and must be domain joined device
#------------------------------

Call with: Execute function using target Server IPv4, TargetIPAddres

Enter-RemoteConnection -TargetIPAddress "10.1.1.3"

# Username: Administrator
# Password: Password1

#==========================================================================
# Function 5 - New-ADOUFromCSV & New-ADUserFromCSV 
#------------------------------

Call with: Execute functions using CSV folder path (Passed Variable or defautl - "C:\Powershell\CSV\adusers.csv")
# This has a default path of "C:\Powershell\CSV\adusers.csv" - if not passed it will try this "\location\name.csv"

Call with: Execute the function "New-ADOUFromCSV" & "New-ADUserFromCSV "

New-ADOUFromCSV

New-ADUserFromCSV 

# Username: Administrator
# Password: Password1

# CVS must be stored in the passed location or the default -"C:\Powershell\CSV\adusers.csv"
# Sub Functions
# function Test-ADOU
# function Test-ADUser
# function Get-ADDomainInfo
# function New-ADUserAccount

#==========================================================================
# Function 6 - New-ADComputerObjectFromServer
#------------------------------

Call with: Execute functions using target ClientIPAddress (Optional variables: PSSession & ComputerOU)

New-ADComputerObjectFromServer -ClientIPAddress "10.1.1.102"

New-ADComputerObjectFromServer -ClientIPAddress "10.1.1.102" -PSSession $PSSession 

# Username: Administrator
# Password: Password1

#==========================================================================
# Function 7 - New-DhcpService
#------------------------------

Call with: Execute the function  "New-dhcpService"

New-DhcpService

#==========================================================================
# Function 8 - Get-TopTenSystemErrorsRemoteg
#------------------------------

Call with: Execute the function "Get-TopTenSystemErrorsRemote" (Passed Variable or defautl - "localhost")

Get-TopTenSystemErrorsRemote -TargetIPAddress "10.1.1.102"

Get-TopTenSystemErrorsRemote

# Username: Administrator
# Password: Password1

#==========================================================================
# Function 9 - New-DiskCleanupTask
#------------------------------

Call with: Execute functions using TargetIPAddress (Passed Variable or defautl - "localhost")

New-DiskCleanupTask -TargetIPAddress "10.1.1.3"

New-DiskCleanupTask

# Username: Administrator
# Password: Password1

#==========================================================================
# Function 10 - New-MickAndMacksSDriveGPO
#------------------------------

Call with: Execute the function "New-MickAndMacksSDriveGPO"

New-MickAndMacksSDriveGPO

# Username: Administrator
# Password: Password1

#==========================================================================
# Function 11 - 
#------------------------------

