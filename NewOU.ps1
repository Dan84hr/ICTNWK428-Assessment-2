
function Test-ADOU { 
    param(
        [string] $ouname
    )
return ([bool] (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq 'OU=$($ouname), $((Get-ADDomain).distinguishedName)'"))
}


function New-ADOU {
    param (
        [string] $newOUName,
        [string] $newDescription
    )
    if ( -not (Test-ADOU -ouname $newOUName)) {
         New-ADOrganizationalUnit
            -Name $newOUName -Path (Get-ADDomain).distinguishedName
            -Description $newDescription
            -ProtectedFromAccidentalDeletion $true
    }
}

# ---------------------------------------------------------------------------

$allOUToBeAdded = @(
                        Import-Csv -LiteralPath C:\Users\Administrator\Documents\supportingDocuments\adusers.csv
                    )


foreach($adou in $allOUToBeAdded){
    
    create-adou -newADOUName $adou.OU -newADOUDescription $adou.Description

}

# -------------------------------------------------------------------------------