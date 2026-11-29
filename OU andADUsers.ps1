
# Generic function to test If OU exists
function Test-ADOU {
    param(
        [string]$newOUName
    )
    $DomainDistName = (Get-ADDomain).DistinguishedName
    $OU = Get-ADOrganizationalUnit `
        -Filter "DistinguishedName -eq 'OU=$newOUName,$DomainDistName'"
    return [bool]$OU
}
# ---------------------------------------------------------------------------------

# function Test if AD usser accoutn exist
function Test-ADUser { 
    param(
        [string] $samaccountname
    )
return ([bool] (Get-ADUser -Filter "SamAccountName -eq '$samaccountname'"))
}
# ---------------------------------------------------------------------------------

# Function for get the AD domain Info
function Get-ADDomainInfo{
    param(
    [string] $addomainProperty
    )
    return (Get-ADDomain | Select-Object -Property $addomainProperty)
}
# ---------------------------------------------------------------------------------

# Generic function to create a new OU if needed
function New-ADOU {
    param(
        [Parameter(Mandatory)]
        [string]$newOUName,
        [string]$newOUDescription
    )
    if (-not (Test-ADOU -OUName $newOUName)) {
        $domainDistName = (Get-ADDomain).DistinguishedName
        try {
            New-ADOrganizationalUnit `
                -Name $newOUName `
                -Path $domainDistName `
                -Description $newOUDescription `
                -ProtectedFromAccidentalDeletion $true `
                -ErrorAction Stop
            Write-Host "Organisational Unit '$newOUName' successfully created." `
                -ForegroundColor Green
        }
        catch {
            Write-Host "Unable to create Organisational Unit '$newOUName': $($_.Exception.Message)" `
                -ForegroundColor Red
        }
    }
    else {
        Write-Host "Organisational Unit '$NewOUName' already exists." `
            -ForegroundColor Yellow
    }
}

# Function to create new AD Users
function New-ADUserAccount{
    param(
    [string] $newADUserFirstname,
    [string] $newADUserLastname,
    [string] $accountOUName,
    [string] $newOUDescription
    )

    $userfullname = "$($newADUserFirstname) $($newADUserLastname)" 
    $samaccountname = "$($newADUserFirstname).$($newADUserLastname)"

    $domainDNSRoot = Get-ADDomainInfo -addomainProperty "DNSRoot"
    $domainDistName = (Get-ADDomain).DistinguishedName
    $pricipalname = "$($samaccountname)@$($domainDNSRoot.DNSRoot)"

    if (-not (Test-ADOU -NewOUName $accountOUName)) {
        New-ADOU -NewOUName $accountOUName -NewOUDescription $NewOUDescription
    }
    else {
        Write-Host "Organisational Unit '$NewOUName' already exists." `
            -ForegroundColor Yellow
    }
    if (Test-ADUser -samaccountname $samaccountname) {
            write-host "User account for $($samaccountname) already exists in ADUC" -ForegroundColor Yellow
    }
    else {
        New-ADUser -GivenName $newADUserFirstname `
            -Surname $newADUserLastname `
            -Name $userfullname `
            -DisplayName $userfullname `
            -SamAccountName $samaccountname `
            -UserPrincipalName $pricipalname `
            -AccountPassword (ConvertTo-SecureString "Password1" -AsPlainText -Force) `
            -Path "OU=$accountOUName,$domainDistName" `
            -Enabled $true `
            -ErrorAction Stop
            # -AccountPassword (ConvertTo-SecureString (Read-Host "please enter password") -AsPlainText -Force) `

        if (Test-ADUser -samaccountname $samaccountname) {
            write-host "User accounn for $($userfullname) has been created." -ForegroundColor green
        }
    }
}

# Import CSV file containing new OU details - to hastable and the test/Create OU's
# -----------------------------------------
# Fuction uses CSV to Test/Create OU's
function Import-ADOUFromCSV {
        param(
        [string]$CSVPath = "C:\adusers.csv"
    )
    Import-Module "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" -Force
     # Import CSV file containing new OU details
    $AllOUsToBeAdded = @(
                        Import-Csv -LiteralPath $CSVPath -ErrorAction Stop
                    )
    # $AllOUsToBeAdded = Import-Csv -LiteralPath $CSVPath -ErrorAction Stop
    $Credential = Get-Credential -Credential Administrator
    $PSSession = New-PSSession -ComputerName 192.168.20.3 -Credential $Credential

    Install-SystemAdminModule -PSSession $PSSession

    Invoke-Command -Session $PSSession `
        -ArgumentList (,$AllOUsToBeAdded) `
        -ScriptBlock {
        param($AllOUsToBeAdded)
        # Import required modules
        # -----------------------------------------
        Import-Module ActiveDirectory
        Import-Module "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" -Force

    # Create new Organisational Units
    # -------------------------------------------
        foreach ($ADOU in $AllOUsToBeAdded) {
            New-ADOU `
                -NewOUName $ADOU.OU `
                -NewOUDescription $ADOU.Description
        }
    }
}




# Import CSV file containing new AD User details
# -----------------------------------------
function Import-ADUserFromCSV 
{
    param(
        [string]$CSVPath = "C:\adusers.csv"
    )
    Import-Module "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" -Force
    # Import CSV file
    $AllOUsToBeAdded = @(
                        Import-Csv -LiteralPath $CSVPath -ErrorAction Stop
                    )
    # Establish remote PowerShell session
    $Credential = Get-Credential -Credential Administrator
    $PSSession = New-PSSession `
        -ComputerName 192.168.20.3 `
        -Credential $Credential
    # Check / Copy SystemAdmin module on/to remote server
    Install-SystemAdminModule -PSSession $PSSession
    # Create AD user accounts on domain controller
    Invoke-Command -Session $PSSession `
        -ArgumentList (,$AllADUsersToBeAdded) `
        -ScriptBlock {
        param($AllADUsersToBeAdded)
        # Import required modules
        Import-Module ActiveDirectory
        Import-Module "C:\Powershell\PSModules\SystemAdmin\system_admin.psm1" -Force
        # Create AD user accounts
        foreach ($ADUser in $AllADUsersToBeAdded) {
            New-ADUserAccount `
                -newADUserFirstname $ADUser.Firstname `
                -newADUserLastname $ADUser.Surname `
                -accountOUName $ADUser.OU `
                -newOUDescription $ADUser.Description
        }
    }
    # Close remote PowerShell session
    Remove-PSSession -Session $PSSession
}



<#
New-ADUserAccount `
    -newADUserFirstname (Read-Host "Please enter the first name") `
    -newADUserLastname (Read-Host "Please enter the surname") `
    -AccountOUName "HR" `
    -NewOUDescription "HR OU"

New-ADUserAccount `
    -newADUserFirstname (Read-Host "Please enter the first name") `
    -newADUserLastname (Read-Host "Please enter the surname") `
    -accountOUName (Read-Host "Please enter the OU Name") `
    -newOUDescription (Read-Host "Please enter the OU Description")
    
$testou = "HR"
New-ADOU -newOUName "HR" -newOUDescription "HR OU"
Write-Host "OU=$($testou),$((Get-ADDomain).distinguishedName)"

#>



#===============================================================================


# Generic function to test If OU exists
<#
function Test-ADOU {
    param(
        [Parameter(Mandatory)]
        [string]$NewOUName
    )
    $DomainDisName = (Get-ADDomain).DistinguishedName
    $ExistingOU = Get-ADOrganizationalUnit `
        -SearchBase $DomainDisName `
        -SearchScope OneLevel `
        -Filter * |
        Where-Object { $_.Name -eq $NewOUName }
    return [bool]$ExistingOU
}

# Generic function to test If OU exists
function Test-ADOU { 
    param(
        [string] $ouname
    )
    $DomainDistName = (Get-ADDomain).DistinguishedName
    return ([bool] (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq 'OU=$($ouname),$DomainDistName)'"))
}
#>

<#
# function check-aduser {
function Test-ADUser { 
    param(
        [string] $samaccountname
    )
return ([bool] (Get-ADUser -Filter "SamAccountName -eq '$samaccountname'"))
}
#>


function Test-ADUser {
    param(
        [string]$samaccountname
    )
    Write-Host "Checking AD user: $samaccountname"
    $User = Get-ADUser -Filter "SamAccountName -eq '$samaccountname'"
    Write-Host "AD user lookup completed."
    return [bool]$User
}



# Generic function to test If OU exists
function Test-ADOU {
    param(
        [string]$newOUName
    )
    $DomainDistName = (Get-ADDomain).DistinguishedName
    $OU = Get-ADOrganizationalUnit `
        -Filter "DistinguishedName -eq 'OU=$newOUName,$DomainDistName'"
    return [bool]$OU
}




<#
# Function to create new AD Users
function New-ADUserAccount{
    param(
    [string] $newADUserFirstname,
    [string] $newADUserLastname,
    [string] $AccountOUName,
    [string] $NewOUDescription
    )

    $userfullname = "$($newADUserFirstname) $($newADUserLastname)" 
    $samaccountname = "$($newADUserFirstname).$($newADUserLastname)"

    $domainDNSRoot = Get-ADDomainInfo -addomainProperty "DNSRoot"
    $DomainDistName = (Get-ADDomain).DistinguishedName
    $pricipalname = "$($samaccountname)@$($domainDNSRoot.DNSRoot)"

    # The New-ADOU function already check to confirm if an OU already exists, or will create the OU
    New-ADOU -NewOUName $AccountOUName `
        -NewOUDescription $NewOUDescription

    if (Test-ADUser -samaccountname $samaccountname) {
            write-host "User account for $($samaccountname) already exists in ADUC" -ForegroundColor Yellow
    }
    else {
        New-ADUser -GivenName $newADUserFirstname `
            -Surname $newADUserLastname `
            -Name $userfullname `
            -DisplayName $userfullname `
            -SamAccountName $samaccountname `
            -UserPrincipalName $pricipalname `
            -AccountPassword (ConvertTo-SecureString "Password1" -AsPlainText -Force) `
            -Path "OU=$AccountOUName,$DomainDistName" `
            -Enabled $true `
            -ErrorAction Stop

            # -AccountPassword (ConvertTo-SecureString (Read-Host "please enter password") -AsPlainText -Force) `


        if (Test-ADUser -samaccountname $samaccountname) {
            write-host "User accounn for $($samaccountname) has been created." -ForegroundColor green
        }
    }
}
#>
