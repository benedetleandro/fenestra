$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$exe = Join-Path $root 'bin\Fenestra.exe'

if (-not (Test-Path $exe)) { throw "Build first: .\build.ps1" }

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('fenestra-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path (Join-Path $tmp 'assets') | Out-Null

$index = @'
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<script type="module" crossorigin src="/assets/app.js"></script>
<link rel="stylesheet" href="/assets/app.css">
</head>
<body><h1>fixture</h1></body>
</html>
'@

Set-Content -Path (Join-Path $tmp 'index.html') -Value $index -Encoding UTF8
Set-Content -Path (Join-Path $tmp 'assets\app.js') -Value 'console.log("ok")' -Encoding UTF8
Set-Content -Path (Join-Path $tmp 'assets\app.css') -Value 'body{background:#000}' -Encoding UTF8
Set-Content -Path (Join-Path $tmp 'data.json') -Value '{"ok":true}' -Encoding UTF8
Set-Content -Path (Join-Path $tmp '.env') -Value 'SECRET=1' -Encoding UTF8
New-Item -ItemType Directory -Force -Path (Join-Path $tmp '.git') | Out-Null
Set-Content -Path (Join-Path $tmp '.git\config') -Value 'secret' -Encoding UTF8
New-Item -ItemType Directory -Force -Path (Join-Path $tmp '.well-known') | Out-Null
Set-Content -Path (Join-Path $tmp '.well-known\ok.txt') -Value 'ok' -Encoding UTF8
New-Item -ItemType Directory -Force -Path (Join-Path $tmp 'listing') | Out-Null
Set-Content -Path (Join-Path $tmp 'listing\visible.txt') -Value 'v' -Encoding UTF8
Set-Content -Path (Join-Path $tmp 'listing\.hidden') -Value 'h' -Encoding UTF8

$script:fail = 0

function Check {
    param([string]$Name, [string]$Expected, [string]$Actual)
    if ($Actual -eq $Expected) {
        Write-Host ("  ok   {0}" -f $Name) -ForegroundColor Green
    }
    else {
        Write-Host ("  FAIL {0} (expected {1}, got {2})" -f $Name, $Expected, $Actual) -ForegroundColor Red
        $script:fail++
    }
}

$env:FENESTRA_NO_OPEN = '1'

# Windows can refuse to start the binary before any of our code runs. The error
# message is localized and says nothing useful, so look for the Code Integrity
# event that names this file and explain the actual cause.
try {
    $proc = Start-Process -FilePath $exe -ArgumentList ('"' + (Join-Path $tmp 'index.html') + '"') -PassThru -ErrorAction Stop
}
catch {
    Write-Host ("`nCould not start {0}." -f $exe) -ForegroundColor Red
    Write-Host ("  " + $_.Exception.Message) -ForegroundColor Red

    # The event is written a moment after the failure, so retry briefly.
    $blocked = $null
    for ($i = 0; $i -lt 5 -and -not $blocked; $i++) {
        if ($i -gt 0) { Start-Sleep -Milliseconds 400 }
        $blocked = Get-WinEvent -FilterHashtable @{
            LogName   = 'Microsoft-Windows-CodeIntegrity/Operational'
            Id        = 3077
            StartTime = (Get-Date).AddMinutes(-2)
        } -ErrorAction SilentlyContinue | Where-Object { $_.Message -match 'Fenestra' }
    }

    if ($blocked) {
        Write-Host "`nWindows blocked the binary before it ran (Code Integrity event 3077)." -ForegroundColor Yellow
        Write-Host "On Windows 11 this is normally Smart App Control, policy VerifiedAndReputableDesktop:" -ForegroundColor Yellow
        Write-Host "it refuses binaries it cannot vouch for, offers no 'run anyway', and blocks every" -ForegroundColor Yellow
        Write-Host "new build because the hash changes. Options: sign the binary, or turn Smart App" -ForegroundColor Yellow
        Write-Host "Control off (irreversible without reinstalling Windows). CI is unaffected." -ForegroundColor Yellow
        Remove-Item Env:\FENESTRA_NO_OPEN -ErrorAction SilentlyContinue
        Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
        exit 2
    }
    throw
}

try {
    $port = 0
    for ($i = 0; $i -lt 60; $i++) {
        Start-Sleep -Milliseconds 200
        $conn = Get-NetTCPConnection -OwningProcess $proc.Id -State Listen -ErrorAction SilentlyContinue
        if ($conn) { $port = $conn[0].LocalPort; break }
    }
    if (-not $port) { throw 'server did not start' }

    $base = "http://127.0.0.1:$port"

    $r = Invoke-WebRequest -Uri "$base/" -UseBasicParsing
    Check 'GET / returns 200' '200' $r.StatusCode
    Check 'GET / is html' 'True' ($r.Headers['Content-Type'] -like 'text/html*')
    Check 'GET / serves index' 'True' ($r.Content -like '*fixture*')

    $r = Invoke-WebRequest -Uri "$base/assets/app.js" -UseBasicParsing
    Check 'GET .js returns 200' '200' $r.StatusCode
    Check 'GET .js has javascript MIME' 'True' ($r.Headers['Content-Type'] -like 'text/javascript*')

    $r = Invoke-WebRequest -Uri "$base/assets/app.css" -UseBasicParsing
    Check 'GET .css has css MIME' 'True' ($r.Headers['Content-Type'] -like 'text/css*')

    $r = Invoke-WebRequest -Uri "$base/data.json" -UseBasicParsing
    Check 'GET .json has json MIME' 'True' ($r.Headers['Content-Type'] -like 'application/json*')

    $r = Invoke-WebRequest -Uri "$base/rota/qualquer" -UseBasicParsing
    Check 'SPA fallback returns 200' '200' $r.StatusCode

    Check 'missing asset returns 404' '404' (curl.exe -s -o NUL -w '%{http_code}' "$base/nao-existe.png")
    Check 'traversal returns 403' '403' (curl.exe -s -o NUL -w '%{http_code}' --path-as-is "$base/../SECRET/")
    Check 'encoded traversal returns 403' '403' (curl.exe -s -o NUL -w '%{http_code}' --path-as-is "$base/%2e%2e/SECRET/")
    Check 'alternate data stream returns 403' '403' (curl.exe -s -o NUL -w '%{http_code}' --path-as-is "$base/index.html::`$DATA")
    Check '.env returns 403' '403' (curl.exe -s -o NUL -w '%{http_code}' "$base/.env")
    Check '.git/config returns 403' '403' (curl.exe -s -o NUL -w '%{http_code}' "$base/.git/config")
    Check '.well-known still works' '200' (curl.exe -s -o NUL -w '%{http_code}' "$base/.well-known/ok.txt")
    Check 'listing hides dotfiles' 'False' ([bool]((curl.exe -s "$base/listing/") -match '\.hidden'))

    $r = Invoke-WebRequest -Uri "$base/" -UseBasicParsing
    $etag = [string]$r.Headers['ETag']
    $lastModified = [string]$r.Headers['Last-Modified']
    Check 'ETag is present' 'True' ([bool]$etag)
    Check 'Last-Modified is present' 'True' ([bool]$lastModified)
    Check 'If-None-Match returns 304' '304' (curl.exe -s -o NUL -w '%{http_code}' -H "If-None-Match: $etag" "$base/")
    Check 'If-Modified-Since returns 304' '304' (curl.exe -s -o NUL -w '%{http_code}' -H "If-Modified-Since: $lastModified" "$base/")
    Check 'Host tampering returns 403' '403' (curl.exe -s -o NUL -w '%{http_code}' -H 'Host: evil.example' "$base/")

    Check 'Range returns 206' '206' (curl.exe -s -o NUL -w '%{http_code}' -H 'Range: bytes=0-9' "$base/assets/app.js")
    Check 'Range has Content-Range' 'True' ([bool]((curl.exe -s -D - -o NUL -H 'Range: bytes=0-9' "$base/assets/app.js") -match 'Content-Range: bytes 0-9/'))
    Check 'open-ended Range returns 206' '206' (curl.exe -s -o NUL -w '%{http_code}' -H 'Range: bytes=5-' "$base/assets/app.js")
    Check 'unsatisfiable Range returns 416' '416' (curl.exe -s -o NUL -w '%{http_code}' -H 'Range: bytes=99999-' "$base/assets/app.js")

    $portTest = Get-Random -Minimum 55000 -Maximum 60000
    $proc2 = Start-Process -FilePath $exe -ArgumentList @('--port', "$portTest", ('"' + (Join-Path $tmp 'index.html') + '"')) -PassThru
    $bound = $false
    for ($i = 0; $i -lt 40; $i++) {
        Start-Sleep -Milliseconds 200
        if (Get-NetTCPConnection -OwningProcess $proc2.Id -State Listen -ErrorAction SilentlyContinue) { $bound = $true; break }
    }
    Check '--port binds the requested port' 'True' ([string]$bound)
    Check '--port serves the fixture' 'True' ([bool]((curl.exe -s "http://127.0.0.1:$portTest/") -like '*fixture*'))
    $procB = Start-Process -FilePath $exe -ArgumentList ('"' + (Join-Path $tmp 'index.html') + '"') -PassThru
    Start-Sleep -Seconds 3
    Check 'second launch exits (single instance)' 'True' ([string]$procB.HasExited)
    if (-not $procB.HasExited) { Stop-Process -Id $procB.Id -Force -ErrorAction SilentlyContinue }

    $proj = Join-Path $tmp 'proj'
    New-Item -ItemType Directory -Force (Join-Path $proj 'dist') | Out-Null
    Set-Content (Join-Path $proj 'index.html') '<script type="module" src="/src/main.tsx"></script>' -Encoding UTF8
    Set-Content (Join-Path $proj 'dist\index.html') '<!doctype html><h1>built-app</h1>' -Encoding UTF8
    $portSrc = Get-Random -Minimum 55000 -Maximum 60000
    $procSrc = Start-Process -FilePath $exe -ArgumentList @('--serve', '--port', "$portSrc", "`"$proj\index.html`"") -PassThru
    $boundSrc = $false
    for ($i = 0; $i -lt 40; $i++) {
        Start-Sleep -Milliseconds 200
        if (Get-NetTCPConnection -OwningProcess $procSrc.Id -State Listen -ErrorAction SilentlyContinue) { $boundSrc = $true; break }
    }
    Check 'source entry starts a server' 'True' ([string]$boundSrc)
    Check 'source entry serves the dist build' 'True' ([bool]((curl.exe -s "http://127.0.0.1:$portSrc/") -like '*built-app*'))

    $secret = Join-Path ([System.IO.Path]::GetTempPath()) ('fenestra-secret-' + [guid]::NewGuid().ToString('N') + '.txt')
    Set-Content -Path $secret -Value 'top secret' -Encoding UTF8
    try {
        New-Item -ItemType SymbolicLink -Path (Join-Path $tmp 'leak.txt') -Target $secret -ErrorAction Stop | Out-Null
        Check 'symlink escaping root returns 403' '403' (curl.exe -s -o NUL -w '%{http_code}' "$base/leak.txt")
    }
    catch {
        Write-Host '  skip symlink test (no privilege to create one)' -ForegroundColor Yellow
    }
    finally {
        Remove-Item $secret -Force -ErrorAction SilentlyContinue
    }
}
finally {
    Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
    if ($proc2) { Stop-Process -Id $proc2.Id -Force -ErrorAction SilentlyContinue }
    if ($procSrc) { Stop-Process -Id $procSrc.Id -Force -ErrorAction SilentlyContinue }
    Remove-Item Env:\FENESTRA_NO_OPEN -ErrorAction SilentlyContinue
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

if ($script:fail -gt 0) {
    Write-Host ("`n{0} test(s) failed" -f $script:fail) -ForegroundColor Red
    exit 1
}

Write-Host "`nall tests passed" -ForegroundColor Green
