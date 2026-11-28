
# function check-aduser {
function Test-ADUser { 
    param(
        [string] $samaccountname
    )
return ([bool] (Get-ADUser -Filter "SamAccountName -eq '$samaccountname'"))
}

# ---------------------------------------------------------------------------------
function Get-ADDomainInfo{
    param(
    [string] $addomainProperty
    )
    return (Get-ADDomain | Select-Object -Property $addomainProperty)
}


# ---------------------------------------------------------------------------------

# function create-aduser{
function New-ADUser{
    param(
    [string] $newADUserFirstname,
    [string] $newADUserLastname
    )

    $userfullname = "$($newADUserFirstname) $($newADUserLastname)" 
    $samaccountname = "$($newADUserFirstname).$($newADUserLastname)"

    $domainDNSRoot = Get-ADDomainInfo -addomainProperty "DNSRoot"
    $pricipalname = "$($samaccountname)@$($domainDNSRoot.DNSRoot)"

#    if (-not (Test-ADUser -samaccountname $samaccountname)) {

    if (Test-ADUser -samaccountname $samaccountname) {
            write-host "User account for $($samaccountname) already exists in ADUC" -ForegroundColor Yellow
    }
    else {
        New-ADUser -GivenName $newADUserFirstname `
            -Surname $newADUserLastname `
            -Name $userfullname `
            -SamAccountName $samaccountname `
            -UserPrincipalName $pricipalname `
            -AccountPassword (ConvertTo-SecureString "Password1" -AsPlainText -Force)
        #    -AccountPassword (ConvertTo-SecureString (Read-Host "please enter password") -AsPlainText -Force) `
            -Enabled $true

        if (Test-ADUser -samaccountname $samaccountname) {
            write-host "User accounn for $($samaccountname) has been created." -ForegroundColor green
        }
    }
}


# --------------------------------------------------------------------------------
# Can be run with this method (CSV file)
# ---------------------------------------------------------------------------------
$alluserToBeAdded = @(
                    Import-Csv -Literal Path C:\Users\Administrator\Documents\supporting Documents\adusers.csv
                    )

# Can be run with this method (CSV file)
foreach($user in $alluserToBeAdded) {
    New-ADUser
    -newADUserFirstname ($user).Firstname -newADUserLastname $user.Surname
    }

# OR This method (CSV file)
$alluserToBeAdded | For Each-Object{
    write-host $_.Firstname
}
# ---------------------------------------------------------------------------------


# Can be run with this method (CSV file)
foreach($user in $alluserToBeAdded) {
    New-ADUser
    -newADUserFirstname ($user).Firstname -newADUserLastname $user.Surname 
}


