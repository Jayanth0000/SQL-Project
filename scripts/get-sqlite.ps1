$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$tool = Join-Path $root 'tools\sqlite3.exe'
if (-not (Test-Path -LiteralPath $tool)) {
    Write-Host 'Downloading portable SQLite from sqlite.org (no system installation)...'
    New-Item -ItemType Directory -Path (Join-Path $root 'tools') -Force | Out-Null
    $archive = Join-Path $root ('tools\download-' + [guid]::NewGuid().ToString('N') + '.zip')
    try {
        Invoke-WebRequest 'https://www.sqlite.org/2026/sqlite-tools-win-x64-3550000.zip' -OutFile $archive -UseBasicParsing
        $expected = 'DC37D68B0009281E489531DBD76B078161E5D002A08056EC4F79E6E31542EBFE'
        # Use .NET directly so bootstrap works even when Get-FileHash is unavailable.
        $sha256 = [Security.Cryptography.SHA256]::Create()
        $stream = [IO.File]::OpenRead($archive)
        try {
            $actual = [BitConverter]::ToString($sha256.ComputeHash($stream)).Replace('-', '')
        } finally { $stream.Dispose(); $sha256.Dispose() }
        if ($actual -ne $expected) {
            throw 'SQLite package checksum mismatch; refusing to extract.'
        }
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip = [IO.Compression.ZipFile]::OpenRead($archive)
        try {
            $entries = @($zip.Entries | Where-Object Name -eq 'sqlite3.exe')
            if ($entries.Count -ne 1) { throw 'Unexpected SQLite archive layout.' }
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entries[0], $tool, $false)
        } finally { $zip.Dispose() }
    } finally {
        if (Test-Path -LiteralPath $archive) { Remove-Item -LiteralPath $archive }
    }
}
$tool
