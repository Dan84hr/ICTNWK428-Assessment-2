
Enable-PSRemoting -Force


function Connect-DomainComputer {
    param (
        [Parameter(Mandatory = $true)]
        [string] $ComputerName,

        [PSCredential] $Credential
    )

    # Check whether the client computer is domain joined
    $ComputerSystem = Get-CimInstance -ClassName Win32_ComputerSystem

    if (-not $ComputerSystem.PartOfDomain) {
        Write-Host "Client computer is not joined to a domain." -ForegroundColor Red
        return
    }

    # Configure the PowerShell session parameters
    $SessionParams = @{
        ComputerName = $ComputerName
        ErrorAction  = "Stop"
    }

    # Add credentials if supplied
    if ($Credential) {
        $SessionParams.Credential = $Credential
    }

    # Establish the remote PowerShell session
    try {
        $PSSession = New-PSSession @SessionParams

        Write-Host "Successfully connected to $ComputerName." -ForegroundColor Green

        return $PSSession
    }
    catch {
        Write-Host "Unable to establish PowerShell session: $($_.Exception.Message)" -ForegroundColor Red
        return $null
    }
}



function startPSSession{
    param(
        [String]$trgIPAddress
    )
    Enter-PSSession -ComputerName $trgIPAddress -Credential Administrator
}

function checkConnectionModuleImport { 
    If ((Get-module "rmtConnections")) { 
        return $true
    } 
    Else{
        Import-Module -Name C:\myPSModules\rmtConnections.psm1 -Verbose
    }
}


function establishRemoteConnection{
    param(    
        [string]$rvdIPAddress
    )
    if(checkConnectionModuleImportation){       
       try{
          startPSSession -trgIPAddress $rvdIPAddress
       }
       catch{
          Write-Host "error trying to connect to remote computer"   
       }
    }
}

Export-ModuleMember -Function establishRemoteConnection 



function getComputerName {
    Param($trgIPAddress)
    $rmtComp = New-PSSession -ComputerName $trgIPAddress -Credential Administrator 
    Enter-PSSession -Session $rmtComp
    Invoke-Command -Session $rmtComp -ScriptBlock { 
        get-wmiobject win32_computer System 
    } 
    exit-PSSession
}

