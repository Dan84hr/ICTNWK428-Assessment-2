# This function was supplied, in Assessment 2, for testing 
# !!!! This function had errors and required updating to be abel to run 
function connect-to-computer{
	param(
        [Parameter(Mandatory)]
		[string]$ServerIP
	)	
	# $ServerIP = Read-Host "Enter the Server IP address (e.g., 192.168.115.165)"

	Write-Host "Starting local WinRM service"
	Enable-PSRemoting -Force -SkipNetworkProfileCheck | Out-Null
	Start-Service WinRM -ErrorAction SilentlyContinue

	Set-Item WSMan:\localhost\Client\TrustedHosts -Value $ServerIP -Force
	Set-NetFirewallProfile -Profile Domain,Public,Private -Enabled False

	Write-Host "=== CONNECTING TO SERVER ===" -ForegroundColor Cyan

	$cred = Get-Credential -Message "Enter the Server Administrator credentials ($ServerIP)"
	$session = New-PSSession -ComputerName $ServerIP -Credential $cred

   	# Enter-PSSession -Session $session  # This enter session is to hard to deal with and cant be used to confirm anything

    # Return the session and then use this to write the logs
    # PSSessions connected to run scripts then use the same session to write the log
    return $session
}

Export-ModuleMember -Function @('connect-to-computer')
