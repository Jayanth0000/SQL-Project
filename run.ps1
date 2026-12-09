param([switch]$ResetDemo, [switch]$Interactive)
$ErrorActionPreference = 'Stop'
$OutputEncoding = [Text.UTF8Encoding]::new($false)
Push-Location $PSScriptRoot
try {
    $sqlite = & '.\scripts\get-sqlite.ps1'
    New-Item -ItemType Directory -Path 'data' -Force | Out-Null
    $database = Join-Path $PSScriptRoot 'data\library.db'
    if ($ResetDemo -or -not (Test-Path -LiteralPath $database)) {
        $temporary = Join-Path $PSScriptRoot ('data\build-' + [guid]::NewGuid().ToString('N') + '.tmp')
        try {
            ".bail on`n.read sql/01_schema.sql`n.read sql/02_seed.sql" | & $sqlite $temporary
            if ($LASTEXITCODE -ne 0) { throw 'Database creation failed; existing database preserved.' }
            Move-Item -LiteralPath $temporary -Destination $database -Force
        } finally {
            if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary }
        }
    }
    if ($Interactive) {
        Write-Host 'SQLite console: enter .quit to exit. Foreign keys are enabled.'
        & $sqlite $database -cmd 'PRAGMA foreign_keys=ON;' -cmd '.headers on' -cmd '.mode column'
    } else {
        ".bail on`nPRAGMA foreign_keys=ON;`n.headers on`n.mode column`n.read sql/03_reports.sql`n.read sql/04_transactions.sql" | & $sqlite $database
    }
    if ($LASTEXITCODE -ne 0) { throw 'SQLite execution failed.' }
} catch {
    Write-Error $_ -ErrorAction Continue
    exit 1
} finally { Pop-Location }
