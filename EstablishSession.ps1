Enter-PSSession (New-PSSession -ComputerName 192.168.20.3 -Credential (Get-Credential))

$newPS_Session = Enter-PSSession (
                    New-PSSession -ComputerName 192.168.20.3 -Credential (Get-Credential)
                    )
$PS_Session = Enter-PSSession (
                    New-PSSession -ComputerName 192.168.20.3 -Credential Administrator
                    )
$PS_Session = New-PSSession -ComputerName 192.168.20.3 -Credential Administrator



$Credential = Get-Credential -Credential Administrator
$PS_Session = New-PSSession -ComputerName 192.168.20.3 -Credential $Credential
Enter-PSSession -session $PSSession

# -------------------------------------------------------------------------------------------------------------
$Credential = Get-Credential -Credential Administrator

Enter-PSSession (New-PSSession -ComputerName 192.168.20.3 -Credential Administrator)

$PSSession = New-PSSession -ComputerName 192.168.20.3 -Credential Administrator

$Credential = Get-Credential -Credential Administrator
$PSSession = New-PSSession -ComputerName 192.168.20.3 -Credential $Credential 

Enter-PSSession -Id $PSSession.Id
Enter-PSSession -session $PSSession

Remove-PSSession -Id $PSSession.Id

New-PSSession -ComputerName 192.168.20.3 -Credential Administrator

Get-PSSession


Enter-PSSession -Id 3
Remove-PSSession -Id 5

Exit-PSSession

# Enter-PSSession -Id 2
# Remove-PSSession -Id 1