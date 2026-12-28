# Run as the Windows user who runs the coding clients.
param()
$ErrorActionPreference = 'Stop'
$TaskName = 'Agent Hub Watcher'
if (Get-ScheduledTask -TaskPath '\' | Where-Object { $_.TaskName -eq $TaskName }) {
    Write-Warning "The '$TaskName' task already exists. Left it unchanged. See docs/CLIENTS.md to update it."
    return
}

$Repo = Split-Path -Parent $PSScriptRoot
$PythonW = Join-Path $Repo '.venv\Scripts\pythonw.exe'
$Launcher = Join-Path $PSScriptRoot 'watch-windows.pyw'
$ConfigRoot = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { Join-Path $env:USERPROFILE '.config' }
$Config = Join-Path $ConfigRoot 'agent-hub\client.json'
foreach ($File in $PythonW, $Launcher, $Config) {
    if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { throw "Required file missing: $File" }
}

$User = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
$Principal = New-ScheduledTaskPrincipal -UserId $User -LogonType Interactive -RunLevel Limited
$Arguments = '"{0}" --config "{1}" --timeout 180' -f $Launcher, (Get-Item -LiteralPath $Config).FullName
$Action = New-ScheduledTaskAction -Execute $PythonW -Argument $Arguments -WorkingDirectory $Repo
$Logon = New-ScheduledTaskTrigger -AtLogOn -User $User
$Retry = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(10) -RepetitionInterval (New-TimeSpan -Minutes 10)
$Settings = New-ScheduledTaskSettingsSet -MultipleInstances IgnoreNew -ExecutionTimeLimit ([TimeSpan]::Zero) `
    -RestartCount 999 -RestartInterval (New-TimeSpan -Minutes 1) -StartWhenAvailable `
    -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
Register-ScheduledTask -TaskName $TaskName -TaskPath '\' -Principal $Principal -Action $Action `
    -Trigger @($Logon, $Retry) -Settings $Settings -Description 'Upload queued Agent Hub captures in the background.' | Out-Null
Start-ScheduledTask -TaskPath '\' -TaskName $TaskName
Write-Output "Registered '$TaskName' and requested startup. Check watch.log beside $Config."
