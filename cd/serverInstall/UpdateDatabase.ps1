<#
  Plansoft.org - automatic update of the database schema (Windows PowerShell 5.1 or later).

  1. Reads the version of the database: select name from system_parameters where name like 'VERSION %'
  2. Gets the update scripts (cd/serverInstall/updates/yyyy.mm.dd*.sql) and the packages (updates/Packages/*.sql)
     from GitHub (or from a local folder: -Source), into a new working folder next to the log.
  3. Before the first script (asked first, Enter = yes): a backup of the schema with exp (planner.dmp in the working folder next to the log,
     the format of schema.dmp - restore: imp PLANNER/<password>@<database> FILE=planner.dmp FULL=Y into an empty
     schema). A failed backup stops the update; -NoBackup skips it.
     Then runs, in the order of the dates, every script newer than the version of the database, with SQL*Plus.
     The scripts may contain (plain SQL*Plus syntax - they still run by hand in SQL*Plus / SQL Developer):
        @@Packages/<package>.sql            install a package (from the same download)
        CONNECT sys AS SYSDBA               the next statements as SYS (asks for the password of SYS once)
        CONNECT planner                     the next statements as the owner of the schema again
        --#IF_EXISTS PACKAGE <NAME>         the next line only when the object exists (e.g. USOS packages)
        --#MANUAL <text>                    a step to do by hand - written to the log and shown at the end
     Old style lines "*** install package X" are still understood (converted to @@Packages/X.sql).
  4. Errors: "already exists" kinds of errors (ORA-00955, ORA-01430 ...) are warnings, other errors stop the update;
     the VERSION row of a script which failed is removed - the next run starts from that script again.
  5. At the end: compiles the invalid objects of the schema and reports objects invalid after the update which were
     valid before. Everything is written to the log Update_<date>.txt in the folder of the logs:
     %LOCALAPPDATA%\Plansoft.org\UpdateDatabase (not next to this script - the installer puts it into Program Files,
     where a user cannot write; -LogDir <folder> gives another folder). At the end (success or error) the full path
     of the log is shown and the folder is opened in Explorer.

  Databases older than the last script before -Cutoff (default 2026.01.01) must be updated by hand first.
  Oracle older than 21c: the automatic update stops before any change and lists the scripts to run by hand (exit code 3).

  Usage:  UpdateDatabase.bat   (or)   powershell -ExecutionPolicy Bypass -File UpdateDatabase.ps1
          [-Database localhost:1521/XEPDB1 (asked for when not given)] [-Owner PLANNER] [-Source GitHub|<folder updates>] [-Branch master]
          [-WhatIf]  (only shows what would be done)   [-NoBackup]  (no exp backup before the update)
          [-LogDir <folder>]  (default %LOCALAPPDATA%\Plansoft.org\UpdateDatabase)
  The passwords are asked for (never written to files or logs).
#>
[CmdletBinding()]
param(
  [string] $Database = '',
  [string] $Owner = 'PLANNER',
  [string] $Source = 'GitHub',
  [string] $Repository = 'MaciejSzymczak/Plansoft.org',
  [string] $Branch = 'master',
  [string] $Cutoff = '2026.01.01',
  [string] $SqlPlus = '',
  [string] $LogDir = '',
  [switch] $WhatIf,
  [switch] $NoBackup,
  [System.Security.SecureString] $OwnerPassword,
  [System.Security.SecureString] $SysPassword
)

$ErrorActionPreference = 'Stop'
if (-not $Database) {
  $Database = Read-Host 'Database (Enter = localhost:1521/XEPDB1)'
  if (-not $Database) { $Database = 'localhost:1521/XEPDB1' }
}
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
# the logs and the backups: in the profile of the user (Program Files is read only for users)
if (-not $LogDir) {
  if ($env:LOCALAPPDATA) { $LogDir = Join-Path $env:LOCALAPPDATA 'Plansoft.org\UpdateDatabase' }
  else { $LogDir = Join-Path $scriptDir 'logs' }
}
$stamp   = Get-Date -Format 'yyyyMMdd_HHmmss'
$workDir = Join-Path $LogDir ('Update_' + $stamp)
$logFile = Join-Path $LogDir ('Update_' + $stamp + '.txt')
New-Item -ItemType Directory -Force -Path $workDir | Out-Null
$updDir = Join-Path $workDir 'updates'
$script:runDir = $updDir
$utf8 = New-Object System.Text.UTF8Encoding($false)
# the standard input of SQL*Plus: UTF-8 without the byte order mark (.NET writes the preamble of the console input
# encoding at the start of a redirected input - SQL*Plus would not recognize the first command)
try { [Console]::InputEncoding = $utf8 } catch { }

# errors which mean "it is already done" (a script run again) - warnings, not errors
$benign = @('ORA-00001','ORA-00955','ORA-01430','ORA-01442','ORA-01408','ORA-02260','ORA-02261','ORA-02264','ORA-02275',
            'ORA-01451','ORA-01432','ORA-01434','ORA-01418','ORA-04043','ORA-01920','ORA-01921','ORA-02289','ORA-01927')
$manualSteps = New-Object System.Collections.ArrayList

function Write-Log([string] $text, [string] $color = '') {
  $line = (Get-Date -Format 'HH:mm:ss') + '  ' + $text
  [System.IO.File]::AppendAllText($logFile, $line + "`r`n", $utf8)
  if ($color) { Write-Host $line -ForegroundColor $color } else { Write-Host $line }
}
function Write-LogRaw([string] $text) {
  [System.IO.File]::AppendAllText($logFile, $text + "`r`n", $utf8)
}
# the end of the update (success or error): the full path of the log, the folder of the log opened in Explorer
function Exit-Update([int] $code) {
  Write-Log ('Log: ' + $logFile)
  if ([Environment]::UserInteractive) {
    try { Start-Process -FilePath 'explorer.exe' -ArgumentList ('/select,"' + $logFile + '"') } catch { }
  }
  exit $code
}
function Stop-Update([string] $text, [int] $code = 1) {
  Write-Log $text 'Red'
  Exit-Update $code
}

function Get-Plain([System.Security.SecureString] $s) {
  $p = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($s)
  try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($p) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($p) }
}

function Find-SqlPlus {
  if ($SqlPlus) { if (Test-Path $SqlPlus) { return $SqlPlus } else { Stop-Update ('SQL*Plus not found: ' + $SqlPlus) } }
  $c = Get-Command sqlplus.exe -ErrorAction SilentlyContinue
  if ($c) { return $c.Source }
  foreach ($pattern in @('C:\app\*\product\*\*\bin\sqlplus.exe', 'C:\oraclexe\app\oracle\product\*\server\bin\sqlplus.exe',
                         'C:\oracle\product\*\*\bin\sqlplus.exe', 'C:\app\*\*\product\*\*\bin\sqlplus.exe')) {
    $f = Get-ChildItem -Path $pattern -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($f) { return $f.FullName }
  }
  Stop-Update 'SQL*Plus (sqlplus.exe) not found. Give its path with the parameter -SqlPlus "<folder>\sqlplus.exe".'
}

$script:passwords = @{}
function Get-Password([string] $user) {
  $key = $user.ToUpper()
  if (-not $script:passwords.ContainsKey($key)) {
    $sec = $null
    if ($key -eq 'SYS' -and $SysPassword) { $sec = $SysPassword }
    elseif ($key -ne 'SYS' -and $OwnerPassword) { $sec = $OwnerPassword }
    else { $sec = Read-Host -AsSecureString ('Password of the user ' + $key + ' (database ' + $Database + ')') }
    $script:passwords[$key] = Get-Plain $sec
  }
  return $script:passwords[$key]
}

# SQL*Plus: connects (the password only on the standard input), runs the commands, returns the output
function Invoke-SqlPlus([string] $user, [string] $commands) {
  $sysdba = $user.ToUpper() -eq 'SYS'
  $pw = Get-Password $user
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $script:sqlplusExe
  $psi.Arguments = '-S -L /nolog'
  $psi.UseShellExecute = $false
  $psi.RedirectStandardInput = $true
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError = $true
  $psi.StandardOutputEncoding = $utf8
  $psi.StandardErrorEncoding = $utf8
  # the folder of the scripts: @@Packages/... and the parts of the scripts are found there
  $psi.WorkingDirectory = $(if (Test-Path $script:runDir) { $script:runDir } else { $workDir })
  $psi.EnvironmentVariables['NLS_LANG'] = 'AMERICAN_AMERICA.AL32UTF8'
  $p = [System.Diagnostics.Process]::Start($psi)
  $outTask = $p.StandardOutput.ReadToEndAsync()
  $errTask = $p.StandardError.ReadToEndAsync()
  $stdin = $p.StandardInput
  $stdin.WriteLine('WHENEVER SQLERROR CONTINUE')
  $stdin.WriteLine('CONNECT ' + $user + '/"' + $pw + '"@' + $Database + $(if ($sysdba) { ' AS SYSDBA' } else { '' }))
  $stdin.WriteLine('SET DEFINE OFF')
  $stdin.WriteLine('SET SQLBLANKLINES ON')
  $stdin.WriteLine('SET SERVEROUTPUT ON SIZE UNLIMITED')
  $stdin.WriteLine('SET LINESIZE 4000 PAGESIZE 0 TRIMSPOOL ON TRIMOUT ON FEEDBACK ON')
  $stdin.WriteLine("SELECT '##CONNECTED ' || user FROM dual;")
  $stdin.WriteLine($commands)
  $stdin.WriteLine('EXIT')
  $stdin.Close()
  $p.WaitForExit()
  $out = $outTask.Result + $errTask.Result
  if ($out -notmatch '##CONNECTED') {
    $first = ($out -split "`n" | Where-Object { $_ -match 'ORA-|SP2-|ERROR' } | Select-Object -First 3) -join ' '
    if ($out -match 'ORA-01017') { $script:passwords.Remove($user.ToUpper()) }
    Stop-Update ('Cannot connect to the database as ' + $user.ToUpper() + ': ' + $first)
  }
  return $out
}

function Get-QueryLines([string] $user, [string] $sql) {
  $out = Invoke-SqlPlus $user ("SET FEEDBACK OFF HEADING OFF`r`n" + $sql)
  return @($out -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -match '^##' -and $_ -notmatch '^##CONNECTED' })
}

# ---------------------------------------------------------------------------------------------------------------------
Write-Log ('Plansoft.org database update - ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ', computer ' + $env:COMPUTERNAME + ', Windows user ' + $env:USERNAME)
Write-Log ('Database: ' + $Database + ', schema: ' + $Owner + ', scripts from: ' + $(if ($Source -eq 'GitHub') { 'GitHub ' + $Repository + ' (' + $Branch + ')' } else { $Source }) + $(if ($WhatIf) { ', PREVIEW MODE (no changes)' } else { '' }))
$script:sqlplusExe = Find-SqlPlus
Write-Log ('SQL*Plus: ' + $script:sqlplusExe)

# the version of the database
$installed = @(Get-QueryLines $Owner "SELECT '##V ' || substr(name, 9, 10) FROM system_parameters WHERE name LIKE 'VERSION %' ORDER BY 1;" |
               ForEach-Object { $_.Substring(4).Trim() } | Where-Object { $_ -match '^\d{4}\.\d{2}\.\d{2}$' })
if ($installed.Count -eq 0) { Stop-Update 'The database has no version information (system_parameters: VERSION ...). Update it manually.' }
$current = ($installed | Sort-Object | Select-Object -Last 1)
Write-Log ('Database version: ' + $current)

# the scripts
$pkgDir = Join-Path $updDir 'Packages'
New-Item -ItemType Directory -Force -Path $pkgDir | Out-Null
$datedRx = '^(\d{4}\.\d{2}\.\d{2})[^\\/]*\.sql$'
function Save-Normalized([byte[]] $bytes, [string] $path, [bool] $isPackage = $false) {
  # the files are stored as UTF-8 for SQL*Plus (NLS_LANG AL32UTF8); a file in Windows-1250 is converted
  $strict = New-Object System.Text.UTF8Encoding($false, $true)
  try { $text = $strict.GetString($bytes) } catch { $text = [System.Text.Encoding]::GetEncoding(1250).GetString($bytes) }
  if ($text.Length -gt 0 -and $text[0] -eq [char]0xFEFF) { $text = $text.Substring(1) }
  # SQL*Plus runs a line starting with @ as a script, even inside a comment of a package (@author, @version ...)
  if ($isPackage) { $text = [regex]::Replace($text, '(?m)^([ \t]*)@(author|version|param|return|see|since|throws|deprecated)\b', '$1* @$2') }
  [System.IO.File]::WriteAllText($path, $text, $utf8)
}
$names = @()
if ($Source -eq 'GitHub') {
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  $headers = @{ 'User-Agent' = 'Plansoft-Updater' }
  $api = 'https://api.github.com/repos/' + $Repository + '/contents/cd/serverInstall/updates'
  try {
    $list = Invoke-RestMethod -Uri ($api + '?ref=' + $Branch) -Headers $headers
    $plist = Invoke-RestMethod -Uri ($api + '/Packages?ref=' + $Branch) -Headers $headers
  } catch { Stop-Update ('Cannot get the list of scripts from GitHub: ' + $_.Exception.Message) }
  $names = @($list | Where-Object { $_.type -eq 'file' -and $_.name -match $datedRx } | ForEach-Object { $_.name })
} else {
  if (-not (Test-Path (Join-Path $Source 'Packages'))) { Stop-Update ('The folder ' + $Source + ' does not contain update scripts (no subfolder Packages).') }
  $names = @(Get-ChildItem -Path $Source -File | Where-Object { $_.Name -match $datedRx } | ForEach-Object { $_.Name })
}
function Get-Key([string] $name) { return ([regex]::Match($name, $datedRx)).Groups[1].Value }
$names = @($names | Sort-Object { Get-Key $_ }, { $_ })
$before = @($names | Where-Object { (Get-Key $_) -lt $Cutoff })
$baseline = if ($before.Count -gt 0) { Get-Key ($before | Select-Object -Last 1) } else { '' }
if ($baseline -and $current -lt $baseline) {
  Stop-Update ('The database has version ' + $current + '. The automatic update supports databases from version ' + $baseline +
               ' (scripts from ' + $Cutoff + '). First run the scripts up to ' + $baseline + ' (inclusive) manually.')
}
$pending = @($names | Where-Object { (Get-Key $_) -gt $current -and (Get-Key $_) -ge $Cutoff })
$skippedOld = @($names | Where-Object { (Get-Key $_) -ge $Cutoff -and (Get-Key $_) -lt $current -and $installed -notcontains (Get-Key $_) })
if ($skippedOld.Count -gt 0) {
  Write-Log ('Info: scripts older than the database version, without a VERSION row (skipped, e.g. modules not used by the client): ' + ($skippedOld -join ', '))
}
if ($pending.Count -eq 0) {
  Write-Log ('The database is up to date (version ' + $current + ').') 'Green'
  Exit-Update 0
}
Write-Log ('To run: ' + $pending.Count + ' script(s): ' + ($pending -join ', '))

# 2026-12: the version of Oracle - the update scripts are written for Oracle 21c (containers CDB/PDB, DBMS_SQLSET,
# FETCH FIRST ...). On an older Oracle a script could stop halfway and leave the database partly updated, so the
# automatic update stops before any change and lists the scripts to run by hand. A version which cannot be read
# does not stop the update.
$oraVersion = @(Get-QueryLines $Owner "SELECT '##DBV ' || version FROM product_component_version WHERE product LIKE 'Oracle%' AND ROWNUM = 1;" |
                ForEach-Object { $_.Substring(6).Trim() })
$oraMajor = 0
if ($oraVersion.Count -gt 0 -and $oraVersion[0] -match '^(\d+)\.') { $oraMajor = [int]$Matches[1] }
if ($oraMajor -gt 0) { Write-Log ('Oracle: ' + $oraVersion[0]) } else { Write-Log 'Oracle: the version could not be read - the update goes on' 'Yellow' }
if ($oraMajor -gt 0 -and $oraMajor -lt 21) {
  Write-Log ('Automatic update is not possible: the database runs on Oracle ' + $oraVersion[0] + '. The update scripts are ' +
             'prepared and tested for Oracle 21c or newer (they use e.g. containers CDB/PDB, DBMS_SQLSET, FETCH FIRST); ' +
             'on an older version a script could stop halfway and leave the database partly updated. Nothing was changed.') 'Red'
  Write-Log ('Update the database manually: run these scripts one by one, in this order, in SQL*Plus or SQL Developer ' +
             'as ' + $Owner.ToUpper() + ' (a script with "CONNECT sys AS SYSDBA" asks for the password of SYS), from the folder ' +
             $(if ($Source -eq 'GitHub') { 'cd/serverInstall/updates of https://github.com/' + $Repository + ' (' + $Branch + ')' } else { $Source }) +
             ' - the subfolder Packages is needed too (@@Packages/...):') 'Yellow'
  $i = 0
  foreach ($n in $pending) { $i++; Write-Log ('  ' + $i + '. ' + $n) 'Yellow' }
  Stop-Update ('Automatic update stopped: Oracle ' + $oraVersion[0] + ' is older than 21c - update the database manually (scripts listed above).') 3
}

# download / copy: the scripts to run and all the packages
try {
  if ($Source -eq 'GitHub') {
    foreach ($n in $pending) {
      $item = $list | Where-Object { $_.name -eq $n }
      $tmp = Join-Path $workDir 'download.tmp'
      Invoke-WebRequest -Uri $item.download_url -Headers $headers -UseBasicParsing -OutFile $tmp
      Save-Normalized ([System.IO.File]::ReadAllBytes($tmp)) (Join-Path $updDir $n)
    }
    foreach ($item in ($plist | Where-Object { $_.type -eq 'file' -and $_.name -like '*.sql' })) {
      $tmp = Join-Path $workDir 'download.tmp'
      Invoke-WebRequest -Uri $item.download_url -Headers $headers -UseBasicParsing -OutFile $tmp
      Save-Normalized ([System.IO.File]::ReadAllBytes($tmp)) (Join-Path $pkgDir $item.name) $true
    }
    Remove-Item -Path (Join-Path $workDir 'download.tmp') -ErrorAction SilentlyContinue
  } else {
    foreach ($n in $pending) { Save-Normalized ([System.IO.File]::ReadAllBytes((Join-Path $Source $n))) (Join-Path $updDir $n) }
    foreach ($f in (Get-ChildItem -Path (Join-Path $Source 'Packages') -Filter '*.sql' -File)) {
      Save-Normalized ([System.IO.File]::ReadAllBytes($f.FullName)) (Join-Path $pkgDir $f.Name) $true
    }
  }
} catch { Stop-Update ('Cannot download the scripts: ' + $_.Exception.Message) }
$packages = @{}
Get-ChildItem -Path $pkgDir -Filter '*.sql' -File | ForEach-Object { $packages[$_.BaseName.ToLower()] = $_.Name }
Write-Log ('Scripts and packages (' + $packages.Count + ') downloaded to ' + $updDir)

# objects of the schema (--#IF_EXISTS) and the invalid ones before the update
$objects = @{}
Get-QueryLines $Owner "SELECT '##O ' || object_type || '|' || object_name FROM user_objects;" | ForEach-Object { $objects[$_.Substring(4).ToUpper()] = 1 }
$invalidBefore = @(Get-QueryLines $Owner "SELECT '##I ' || object_type || ' ' || object_name FROM user_objects WHERE status <> 'VALID' ORDER BY 1;" | ForEach-Object { $_.Substring(4) })

# a script -> parts run by one user each (CONNECT), the directives resolved
function Split-Script([string] $name) {
  $text = [System.IO.File]::ReadAllText((Join-Path $updDir $name), $utf8)
  $parts = New-Object System.Collections.ArrayList
  $user = $Owner
  $buf = New-Object System.Text.StringBuilder
  $skipNext = $false
  foreach ($line in ($text -split "`r?`n")) {
    if ($skipNext -and $line.Trim() -ne '') { [void]$buf.AppendLine('-- (skipped: the object does not exist) ' + $line); $skipNext = $false; continue }
    $m = [regex]::Match($line, '^\s*--#IF_EXISTS\s+(\w+(?:\s+BODY)?)\s+(\S+)\s*$', 'IgnoreCase')
    if ($m.Success) {
      $key = ($m.Groups[1].Value -replace '\s+', ' ').ToUpper() + '|' + $m.Groups[2].Value.ToUpper()
      if (-not $objects.ContainsKey($key)) { $skipNext = $true; Write-Log ('  ' + $name + ': the next line skipped - no object ' + $key.Replace('|', ' ') + ' in the schema (module not used)') }
      [void]$buf.AppendLine($line); continue
    }
    $m = [regex]::Match($line, '^\s*--#MANUAL\s+(.*)$', 'IgnoreCase')
    if ($m.Success) { [void]$manualSteps.Add($name + ': ' + $m.Groups[1].Value.Trim()); [void]$buf.AppendLine($line); continue }
    $m = [regex]::Match($line, '^\s*conn(?:ect)?\s+(?:as\s+)?(\w+)(?:\s*/\s*\S*)?(?:\s+as\s+sysdba)?\s*[:;]?\s*$', 'IgnoreCase')
    if ($m.Success -and $m.Groups[1].Value.ToLower() -ne 'by') {
      if ($buf.Length -gt 0) { [void]$parts.Add(@($user, $buf.ToString())) }
      $buf = New-Object System.Text.StringBuilder
      $user = if ($m.Groups[1].Value.ToUpper() -eq 'SYS') { 'SYS' } else { $Owner }
      continue
    }
    $m = [regex]::Match($line, '^\s*\*\*\*\s*install\s+package\s+([\w$#]+)', 'IgnoreCase')
    if ($m.Success) {
      $pk = $m.Groups[1].Value.ToLower()
      if (-not $packages.ContainsKey($pk)) { throw ('no package Packages/' + $pk + '.sql') }
      [void]$buf.AppendLine('@@Packages/' + $packages[$pk]); continue
    }
    if ($line -match '^\s*\*\*\*') { [void]$manualSteps.Add($name + ': ' + $line.Trim().TrimStart('*').Trim()); [void]$buf.AppendLine('-- ' + $line); continue }
    [void]$buf.AppendLine($line)
  }
  if ($buf.ToString().Trim() -ne '') { [void]$parts.Add(@($user, $buf.ToString())) }
  return ,$parts
}

if ($WhatIf) {
  foreach ($n in $pending) {
    $parts = Split-Script $n
    Write-Log ('  ' + $n + ': ' + (($parts | ForEach-Object { $_[0] }) -join ' -> '))
  }
  foreach ($s in $manualSteps) { Write-Log ('  To do manually: ' + $s) 'Yellow' }
  Write-Log 'Preview mode - nothing changed.' 'Green'
  Exit-Update 0
}

# backup of the schema before the first script: exp, the same format as schema.dmp (imp ... FULL=Y)
function Backup-Schema {
  $expExe = Join-Path (Split-Path -Parent $script:sqlplusExe) 'exp.exe'
  if (-not (Test-Path $expExe)) {
    Stop-Update ('exp.exe not found next to SQL*Plus (' + $expExe + '). Run the update with -NoBackup to skip the backup.')
  }
  $dmp = Join-Path $workDir 'planner.dmp'
  $expLog = Join-Path $workDir 'planner_exp.log'
  Write-Log ('Backup of the schema ' + $Owner.ToUpper() + ' (exp) to ' + $dmp + ' - this may take a few minutes ...')
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $expExe
  # no USERID on the command line: exp asks for the user and the password - both are given on the standard input,
  # so the password is not visible in the list of processes
  $psi.Arguments = 'FILE="' + $dmp + '" LOG="' + $expLog + '" OWNER=' + $Owner + ' STATISTICS=NONE'
  $psi.UseShellExecute = $false
  $psi.RedirectStandardInput = $true
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError = $true
  $psi.WorkingDirectory = $workDir
  # the character set of the database (AL32UTF8) - no conversion of the data
  $psi.EnvironmentVariables['NLS_LANG'] = 'AMERICAN_AMERICA.AL32UTF8'
  $p = [System.Diagnostics.Process]::Start($psi)
  $outTask = $p.StandardOutput.ReadToEndAsync()
  $errTask = $p.StandardError.ReadToEndAsync()
  $p.StandardInput.WriteLine($Owner + '@' + $Database)
  $p.StandardInput.WriteLine((Get-Password $Owner))
  $p.StandardInput.Close()
  $p.WaitForExit()
  $out = $outTask.Result + $errTask.Result
  Write-LogRaw ('----- backup: exp ' + $Owner.ToUpper() + ' -----')
  Write-LogRaw $out.TrimEnd()
  # exp: 0 = success, 3 = success with warnings, other = failure
  if (($p.ExitCode -ne 0 -and $p.ExitCode -ne 3) -or -not (Test-Path $dmp)) {
    $first = ($out -split "`n" | Where-Object { $_ -match 'ORA-|EXP-' } | Select-Object -First 3) -join ' '
    Stop-Update ('Backup failed (exp exit code ' + $p.ExitCode + '): ' + $first + ' - nothing was changed. Run the update with -NoBackup to skip the backup.')
  }
  $mb = [math]::Round((Get-Item $dmp).Length / 1MB, 1)
  Write-Log ('  Backup OK: ' + $dmp + ' (' + $mb + ' MB)' + $(if ($p.ExitCode -eq 3) { ' - with warnings, see the log' } else { '' })) 'Green'
}

# run
if ($NoBackup) { Write-Log 'Backup skipped (-NoBackup).' 'Yellow' }
else {
  # the backup may take long and is sometimes not needed - ask (Enter = yes)
  $answer = Read-Host ('Backup of the schema ' + $Owner.ToUpper() + ' (exp) before the update? It may take a long time. [Y/n] (Enter = Y)')
  if ($answer -and $answer.Trim() -match '^(n|no|nie)$') { Write-Log 'Backup skipped (answer: no).' 'Yellow' }
  else { Backup-Schema }
}
$ok = 0
foreach ($n in $pending) {
  $key = Get-Key $n
  Write-Log ('Script ' + $n + ' ...')
  try { $parts = Split-Script $n } catch { Stop-Update ('  ' + $n + ': ' + $_.Exception.Message) }
  Invoke-SqlPlus $Owner ("DELETE FROM system_parameters WHERE name = 'VERSION " + $key + "';`r`nCOMMIT;") | Out-Null
  $errors = New-Object System.Collections.ArrayList
  $warnings = New-Object System.Collections.ArrayList
  $i = 0
  foreach ($part in $parts) {
    $i++
    $partName = $n + '.part' + $i + '.sql'
    [System.IO.File]::WriteAllText((Join-Path $updDir $partName), $part[1], $utf8)
    $out = Invoke-SqlPlus $part[0] ("PROMPT ##START`r`n@" + $partName + "`r`nCOMMIT;`r`nPROMPT ##END")
    Write-LogRaw ('----- ' + $n + ', part ' + $i + ' (' + $part[0] + ') -----')
    Write-LogRaw $out.TrimEnd()
    if ($out -notmatch '##END') { [void]$errors.Add('part ' + $i + ': SQL*Plus did not finish the script') }
    foreach ($l in ($out -split "`r?`n")) {
      $mm = [regex]::Match($l, '\b((?:ORA|SP2)-\d{4,5})\b')
      if (-not $mm.Success) { continue }
      $code = $mm.Groups[1].Value
      if ($code -eq 'ORA-06512') { continue }   # the place of the error - not an error by itself
      if ($benign -contains $code) { [void]$warnings.Add($l.Trim()) } else { [void]$errors.Add($l.Trim()) }
    }
    foreach ($l in ($out -split "`r?`n" | Where-Object { $_ -match 'created with compilation errors' })) { [void]$warnings.Add($l.Trim() + ' (checked at the end)') }
  }
  foreach ($w in $warnings) { Write-Log ('  warning: ' + $w) 'Yellow' }
  if ($errors.Count -gt 0) {
    foreach ($e in ($errors | Select-Object -First 15)) { Write-Log ('  ERROR: ' + $e) 'Red' }
    Invoke-SqlPlus $Owner ("DELETE FROM system_parameters WHERE name = 'VERSION " + $key + "';`r`nCOMMIT;") | Out-Null
    Stop-Update ('Script ' + $n + ' failed - the update stopped (done ' + $ok + ' of ' + $pending.Count +
                 '). Version ' + $key + ' was not saved: remove the cause and run the update again - it starts from this script.')
  }
  Invoke-SqlPlus $Owner ("MERGE INTO system_parameters s USING (SELECT 'VERSION " + $key + "' name FROM dual) v ON (s.name = v.name)`r`n" +
                         "WHEN NOT MATCHED THEN INSERT (name, value) VALUES (v.name, 'INSTALLED');`r`nCOMMIT;") | Out-Null
  $ok++
  Write-Log ('  OK - version ' + $key + ' saved' + $(if ($warnings.Count -gt 0) { ' (warnings: ' + $warnings.Count + ')' } else { '' })) 'Green'
}

# invalid objects: compile, compare with the state before the update
$recompile = @"
BEGIN
  FOR r IN (SELECT object_name, object_type FROM user_objects WHERE status <> 'VALID'
             AND object_type IN ('PACKAGE','PACKAGE BODY','VIEW','TRIGGER','PROCEDURE','FUNCTION','TYPE','TYPE BODY')
             ORDER BY decode(object_type, 'PACKAGE', 1, 'TYPE', 1, 'VIEW', 2, 3)) LOOP
    BEGIN
      IF r.object_type IN ('PACKAGE BODY', 'TYPE BODY') THEN
        EXECUTE IMMEDIATE 'ALTER ' || replace(r.object_type, ' BODY') || ' "' || r.object_name || '" COMPILE BODY';
      ELSE
        EXECUTE IMMEDIATE 'ALTER ' || r.object_type || ' "' || r.object_name || '" COMPILE';
      END IF;
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
  END LOOP;
END;
/
"@
Invoke-SqlPlus $Owner $recompile | Out-Null
$invalidAfter = @(Get-QueryLines $Owner "SELECT '##I ' || object_type || ' ' || object_name FROM user_objects WHERE status <> 'VALID' ORDER BY 1;" | ForEach-Object { $_.Substring(4) })
$newInvalid = @($invalidAfter | Where-Object { $invalidBefore -notcontains $_ })
$oldInvalid = @($invalidAfter | Where-Object { $invalidBefore -contains $_ })
if ($oldInvalid.Count -gt 0) { Write-Log ('Objects invalid already before the update (unchanged): ' + ($oldInvalid -join ', ')) }
$status = 0
if ($newInvalid.Count -gt 0) {
  $status = 2
  Write-Log ('WARNING: objects invalid after the update: ' + ($newInvalid -join ', ')) 'Red'
  $errs = Get-QueryLines $Owner "SELECT '##E ' || name || ' ' || type || ' ' || line || ': ' || substr(text, 1, 300) FROM user_errors WHERE attribute = 'ERROR' AND rownum <= 30 ORDER BY name, type, sequence;"
  foreach ($e in $errs) { Write-Log ('  ' + $e.Substring(4)) 'Red' }
}
$final = (@(Get-QueryLines $Owner "SELECT '##V ' || substr(name, 9, 10) FROM system_parameters WHERE name LIKE 'VERSION %' ORDER BY 1;") | Select-Object -Last 1)
Write-Log ('Scripts run: ' + $ok + '. Database version: ' + $current + ' -> ' + $(if ($final) { $final.Substring(4).Trim() } else { '?' })) 'Green'
foreach ($s in $manualSteps) { Write-Log ('To do manually: ' + $s) 'Yellow' }
if ($status -eq 0) { Write-Log 'Update completed successfully.' 'Green' } else { Write-Log 'Update completed - check the invalid objects (above).' 'Red' }
Exit-Update $status
