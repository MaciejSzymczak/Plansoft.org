<#
  Plansoft.org - automatic update of the database schema (Windows PowerShell 5.1 or later).

  1. Reads the version of the database: select name from system_parameters where name like 'VERSION %'
  2. Gets the update scripts (cd/serverInstall/updates/yyyy.mm.dd*.sql) and the packages (updates/Packages/*.sql)
     from GitHub (or from a local folder: -Source), into a new working folder next to the log.
  3. Runs, in the order of the dates, every script newer than the version of the database, with SQL*Plus.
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
     valid before. Everything is written to the log (logs\Aktualizacja_<date>.txt next to this script).

  Databases older than the last script before -Cutoff (default 2026.01.01) must be updated by hand first.

  Usage:  UpdateDatabase.bat   (or)   powershell -ExecutionPolicy Bypass -File UpdateDatabase.ps1
          [-Database localhost:1521/XEPDB1 (asked for when not given)] [-Owner PLANNER] [-Source GitHub|<folder updates>] [-Branch master]
          [-WhatIf]  (only shows what would be done)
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
  [System.Security.SecureString] $OwnerPassword,
  [System.Security.SecureString] $SysPassword
)

$ErrorActionPreference = 'Stop'
if (-not $Database) {
  $Database = Read-Host 'Baza danych (Enter = localhost:1521/XEPDB1)'
  if (-not $Database) { $Database = 'localhost:1521/XEPDB1' }
}
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $LogDir) { $LogDir = Join-Path $scriptDir 'logs' }
$stamp   = Get-Date -Format 'yyyyMMdd_HHmmss'
$workDir = Join-Path $LogDir ('Aktualizacja_' + $stamp)
$logFile = Join-Path $LogDir ('Aktualizacja_' + $stamp + '.txt')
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
function Stop-Update([string] $text, [int] $code = 1) {
  Write-Log $text 'Red'
  Write-Log ('Log: ' + $logFile)
  exit $code
}

function Get-Plain([System.Security.SecureString] $s) {
  $p = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($s)
  try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($p) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($p) }
}

function Find-SqlPlus {
  if ($SqlPlus) { if (Test-Path $SqlPlus) { return $SqlPlus } else { Stop-Update ('Nie znaleziono SQL*Plus: ' + $SqlPlus) } }
  $c = Get-Command sqlplus.exe -ErrorAction SilentlyContinue
  if ($c) { return $c.Source }
  foreach ($pattern in @('C:\app\*\product\*\*\bin\sqlplus.exe', 'C:\oraclexe\app\oracle\product\*\server\bin\sqlplus.exe',
                         'C:\oracle\product\*\*\bin\sqlplus.exe', 'C:\app\*\*\product\*\*\bin\sqlplus.exe')) {
    $f = Get-ChildItem -Path $pattern -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($f) { return $f.FullName }
  }
  Stop-Update 'Nie znaleziono programu SQL*Plus (sqlplus.exe). Podaj go parametrem -SqlPlus "<ścieżka>\sqlplus.exe".'
}

$script:passwords = @{}
function Get-Password([string] $user) {
  $key = $user.ToUpper()
  if (-not $script:passwords.ContainsKey($key)) {
    $sec = $null
    if ($key -eq 'SYS' -and $SysPassword) { $sec = $SysPassword }
    elseif ($key -ne 'SYS' -and $OwnerPassword) { $sec = $OwnerPassword }
    else { $sec = Read-Host -AsSecureString ('Hasło użytkownika ' + $key + ' (baza ' + $Database + ')') }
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
    Stop-Update ('Nie można połączyć się z bazą jako ' + $user.ToUpper() + ': ' + $first)
  }
  return $out
}

function Get-QueryLines([string] $user, [string] $sql) {
  $out = Invoke-SqlPlus $user ("SET FEEDBACK OFF HEADING OFF`r`n" + $sql)
  return @($out -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -match '^##' -and $_ -notmatch '^##CONNECTED' })
}

# ---------------------------------------------------------------------------------------------------------------------
Write-Log ('Aktualizacja bazy danych Plansoft.org - ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ', komputer ' + $env:COMPUTERNAME + ', użytkownik Windows ' + $env:USERNAME)
Write-Log ('Baza: ' + $Database + ', schemat: ' + $Owner + ', źródło skryptów: ' + $(if ($Source -eq 'GitHub') { 'GitHub ' + $Repository + ' (' + $Branch + ')' } else { $Source }) + $(if ($WhatIf) { ', TRYB PODGLĄDU (bez zmian)' } else { '' }))
$script:sqlplusExe = Find-SqlPlus
Write-Log ('SQL*Plus: ' + $script:sqlplusExe)

# the version of the database
$installed = @(Get-QueryLines $Owner "SELECT '##V ' || substr(name, 9, 10) FROM system_parameters WHERE name LIKE 'VERSION %' ORDER BY 1;" |
               ForEach-Object { $_.Substring(4).Trim() } | Where-Object { $_ -match '^\d{4}\.\d{2}\.\d{2}$' })
if ($installed.Count -eq 0) { Stop-Update 'W bazie nie ma informacji o wersji (system_parameters: VERSION ...). Aktualizację trzeba wykonać ręcznie.' }
$current = ($installed | Sort-Object | Select-Object -Last 1)
Write-Log ('Wersja bazy danych: ' + $current)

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
  } catch { Stop-Update ('Nie można pobrać listy skryptów z GitHub: ' + $_.Exception.Message) }
  $names = @($list | Where-Object { $_.type -eq 'file' -and $_.name -match $datedRx } | ForEach-Object { $_.name })
} else {
  if (-not (Test-Path (Join-Path $Source 'Packages'))) { Stop-Update ('Folder ' + $Source + ' nie zawiera skryptów aktualizacji (brak podfolderu Packages).') }
  $names = @(Get-ChildItem -Path $Source -File | Where-Object { $_.Name -match $datedRx } | ForEach-Object { $_.Name })
}
function Get-Key([string] $name) { return ([regex]::Match($name, $datedRx)).Groups[1].Value }
$names = @($names | Sort-Object { Get-Key $_ }, { $_ })
$before = @($names | Where-Object { (Get-Key $_) -lt $Cutoff })
$baseline = if ($before.Count -gt 0) { Get-Key ($before | Select-Object -Last 1) } else { '' }
if ($baseline -and $current -lt $baseline) {
  Stop-Update ('Baza ma wersję ' + $current + '. Automatyczna aktualizacja obsługuje bazy od wersji ' + $baseline +
               ' (skrypty od ' + $Cutoff + '). Najpierw wykonaj ręcznie skrypty do ' + $baseline + ' włącznie.')
}
$pending = @($names | Where-Object { (Get-Key $_) -gt $current -and (Get-Key $_) -ge $Cutoff })
$skippedOld = @($names | Where-Object { (Get-Key $_) -ge $Cutoff -and (Get-Key $_) -lt $current -and $installed -notcontains (Get-Key $_) })
if ($skippedOld.Count -gt 0) {
  Write-Log ('Informacja: skrypty starsze niż wersja bazy, bez wpisu VERSION (pomijane, np. moduły nieużywane u klienta): ' + ($skippedOld -join ', '))
}
if ($pending.Count -eq 0) {
  Write-Log ('Baza danych jest aktualna (wersja ' + $current + ').') 'Green'
  Write-Log ('Log: ' + $logFile)
  exit 0
}
Write-Log ('Do wykonania: ' + $pending.Count + ' skrypt(ów): ' + ($pending -join ', '))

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
} catch { Stop-Update ('Nie można pobrać skryptów: ' + $_.Exception.Message) }
$packages = @{}
Get-ChildItem -Path $pkgDir -Filter '*.sql' -File | ForEach-Object { $packages[$_.BaseName.ToLower()] = $_.Name }
Write-Log ('Pobrano skrypty i pakiety (' + $packages.Count + ') do ' + $updDir)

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
    if ($skipNext -and $line.Trim() -ne '') { [void]$buf.AppendLine('-- (pominięte: obiekt nie istnieje) ' + $line); $skipNext = $false; continue }
    $m = [regex]::Match($line, '^\s*--#IF_EXISTS\s+(\w+(?:\s+BODY)?)\s+(\S+)\s*$', 'IgnoreCase')
    if ($m.Success) {
      $key = ($m.Groups[1].Value -replace '\s+', ' ').ToUpper() + '|' + $m.Groups[2].Value.ToUpper()
      if (-not $objects.ContainsKey($key)) { $skipNext = $true; Write-Log ('  ' + $name + ': pominięto następną linię - brak obiektu ' + $key.Replace('|', ' ') + ' w schemacie (moduł nieużywany)') }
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
      if (-not $packages.ContainsKey($pk)) { throw ('brak pakietu Packages/' + $pk + '.sql') }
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
  foreach ($s in $manualSteps) { Write-Log ('  Do wykonania ręcznie: ' + $s) 'Yellow' }
  Write-Log 'Tryb podglądu - nic nie zmieniono.' 'Green'
  Write-Log ('Log: ' + $logFile)
  exit 0
}

# run
$ok = 0
foreach ($n in $pending) {
  $key = Get-Key $n
  Write-Log ('Skrypt ' + $n + ' ...')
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
    Write-LogRaw ('----- ' + $n + ', część ' + $i + ' (' + $part[0] + ') -----')
    Write-LogRaw $out.TrimEnd()
    if ($out -notmatch '##END') { [void]$errors.Add('część ' + $i + ': SQL*Plus nie dokończył skryptu') }
    foreach ($l in ($out -split "`r?`n")) {
      $mm = [regex]::Match($l, '\b((?:ORA|SP2)-\d{4,5})\b')
      if (-not $mm.Success) { continue }
      $code = $mm.Groups[1].Value
      if ($code -eq 'ORA-06512') { continue }   # the place of the error - not an error by itself
      if ($benign -contains $code) { [void]$warnings.Add($l.Trim()) } else { [void]$errors.Add($l.Trim()) }
    }
    foreach ($l in ($out -split "`r?`n" | Where-Object { $_ -match 'created with compilation errors' })) { [void]$warnings.Add($l.Trim() + ' (sprawdzane na końcu)') }
  }
  foreach ($w in $warnings) { Write-Log ('  ostrzeżenie: ' + $w) 'Yellow' }
  if ($errors.Count -gt 0) {
    foreach ($e in ($errors | Select-Object -First 15)) { Write-Log ('  BŁĄD: ' + $e) 'Red' }
    Invoke-SqlPlus $Owner ("DELETE FROM system_parameters WHERE name = 'VERSION " + $key + "';`r`nCOMMIT;") | Out-Null
    Stop-Update ('Skrypt ' + $n + ' zakończył się błędem - aktualizacja przerwana (wykonano ' + $ok + ' z ' + $pending.Count +
                 '). Wersja ' + $key + ' nie została zapisana: po usunięciu przyczyny uruchom aktualizację ponownie - zacznie od tego skryptu.')
  }
  Invoke-SqlPlus $Owner ("MERGE INTO system_parameters s USING (SELECT 'VERSION " + $key + "' name FROM dual) v ON (s.name = v.name)`r`n" +
                         "WHEN NOT MATCHED THEN INSERT (name, value) VALUES (v.name, 'INSTALLED');`r`nCOMMIT;") | Out-Null
  $ok++
  Write-Log ('  OK - wersja ' + $key + ' zapisana' + $(if ($warnings.Count -gt 0) { ' (ostrzeżenia: ' + $warnings.Count + ')' } else { '' })) 'Green'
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
if ($oldInvalid.Count -gt 0) { Write-Log ('Obiekty nieprawidłowe już przed aktualizacją (bez zmian): ' + ($oldInvalid -join ', ')) }
$status = 0
if ($newInvalid.Count -gt 0) {
  $status = 2
  Write-Log ('UWAGA: obiekty nieprawidłowe po aktualizacji: ' + ($newInvalid -join ', ')) 'Red'
  $errs = Get-QueryLines $Owner "SELECT '##E ' || name || ' ' || type || ' ' || line || ': ' || substr(text, 1, 300) FROM user_errors WHERE attribute = 'ERROR' AND rownum <= 30 ORDER BY name, type, sequence;"
  foreach ($e in $errs) { Write-Log ('  ' + $e.Substring(4)) 'Red' }
}
$final = (@(Get-QueryLines $Owner "SELECT '##V ' || substr(name, 9, 10) FROM system_parameters WHERE name LIKE 'VERSION %' ORDER BY 1;") | Select-Object -Last 1)
Write-Log ('Wykonano skryptów: ' + $ok + '. Wersja bazy danych: ' + $current + ' -> ' + $(if ($final) { $final.Substring(4).Trim() } else { '?' })) 'Green'
foreach ($s in $manualSteps) { Write-Log ('Do wykonania ręcznie: ' + $s) 'Yellow' }
if ($status -eq 0) { Write-Log 'Aktualizacja zakończona pomyślnie.' 'Green' } else { Write-Log 'Aktualizacja zakończona - sprawdź obiekty nieprawidłowe (powyżej).' 'Red' }
Write-Log ('Log: ' + $logFile)
exit $status
