param(
  [Parameter(Mandatory=$true)][string]$WorkingDirectory,
  [Parameter(Mandatory=$true)][string]$LogPath,
  [Parameter(Mandatory=$true)][string]$Executable,
  [string[]]$CommandArguments = @()
)
$ErrorActionPreference = 'Continue'
Set-Location -LiteralPath $WorkingDirectory
$started = [DateTimeOffset]::Now
$timer = [Diagnostics.Stopwatch]::StartNew()
& $Executable @CommandArguments 2>&1 | ForEach-Object {
  $line = $_.ToString()
  $line = $line -replace 'AIza[0-9A-Za-z_-]{35}', '[REDACTED_FIREBASE_KEY]'
  $line = $line -replace '(?i)(Bearer\s+)[A-Za-z0-9._~-]+', '$1[REDACTED]'
  $line = $line -replace 'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+', '[REDACTED_JWT]'
  $line | Out-File -LiteralPath $LogPath -Encoding utf8 -Append
}
$resultCode = $LASTEXITCODE
$timer.Stop()
[ordered]@{
  executable=$Executable; arguments=$CommandArguments; workingDirectory=$WorkingDirectory;
  startedAt=$started.ToString('o'); finishedAt=[DateTimeOffset]::Now.ToString('o');
  durationSeconds=[Math]::Round($timer.Elapsed.TotalSeconds,3); exitCode=$resultCode
} | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath ($LogPath+'.execution.json') -Encoding utf8
Write-Output ("Finished {0}; exit={1}; seconds={2}; log={3}" -f $Executable,$resultCode,[Math]::Round($timer.Elapsed.TotalSeconds,3),$LogPath)
exit $resultCode
