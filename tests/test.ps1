$ErrorActionPreference = 'Stop'
$OutputEncoding = [Text.UTF8Encoding]::new($false)
$root = Split-Path $PSScriptRoot -Parent
Push-Location $root
try {
    $sqlite = & '.\scripts\get-sqlite.ps1'
    $baseline = ".bail on`n.read sql/01_schema.sql`n.read sql/02_seed.sql`n"
    $results = ($baseline + '.read tests/assertions.sql') | & $sqlite ':memory:' 2>&1
    if ($LASTEXITCODE -ne 0) { throw ('SQL assertions failed: ' + ($results -join "`n")) }
    $results | ForEach-Object { Write-Host $_ }
    $passed = @($results | Where-Object { "$_" -like 'PASS *' }).Count
    if (($results -join "`n") -notmatch 'INTEGRITY ok') { throw 'Integrity check failed.' }
    $negativeCases = @(
        @{Name='duplicate ISBN'; Pattern='UNIQUE constraint failed'; SQL="INSERT INTO books VALUES(99,'9780000000001','Duplicate','Test',2026);"},
        @{Name='bad ISBN'; Pattern='CHECK constraint failed'; SQL="INSERT INTO books VALUES(99,'abcdefghijklm','Bad','Test',2026);"},
        @{Name='missing foreign key'; Pattern='FOREIGN KEY constraint failed'; SQL="INSERT INTO copies VALUES(99,999,'Z',0);"},
        @{Name='double checkout'; Pattern='UNIQUE constraint failed'; SQL="INSERT INTO loans VALUES(99,1,3,'2026-12-09','2026-12-23',NULL);"},
        @{Name='inactive borrower'; Pattern='Member is inactive'; SQL="INSERT INTO loans VALUES(99,2,6,'2026-12-09','2026-12-23',NULL);"},
        @{Name='retired copy'; Pattern='Copy is retired'; SQL="INSERT INTO loans VALUES(99,12,3,'2026-12-09','2026-12-23',NULL);"},
        @{Name='due before borrowing'; Pattern='CHECK constraint failed'; SQL="INSERT INTO loans VALUES(99,2,3,'2026-12-09','2026-12-01',NULL);"},
        @{Name='impossible calendar date'; Pattern='CHECK constraint failed'; SQL="INSERT INTO loans VALUES(99,2,3,'2026-02-30','2026-12-23',NULL);"},
        @{Name='return before borrowing'; Pattern='CHECK constraint failed'; SQL="UPDATE loans SET returned_on='2026-01-01' WHERE loan_id=4;"},
        @{Name='duplicate waiting reservation'; Pattern='UNIQUE constraint failed'; SQL="INSERT INTO reservations VALUES(99,1,3,'2026-12-09','WAITING');"},
        @{Name='case-insensitive email uniqueness'; Pattern='UNIQUE constraint failed'; SQL="INSERT INTO members VALUES(99,'Other','ANAYA@EXAMPLE.TEST','2026-12-09',1);"},
        @{Name='delete referenced book'; Pattern='FOREIGN KEY constraint failed'; SQL='DELETE FROM books WHERE book_id=1;'},
        @{Name='update loan to inactive member'; Pattern='Member is inactive'; SQL='UPDATE loans SET member_id=6 WHERE loan_id=4;'},
        @{Name='update loan to retired copy'; Pattern='Copy is retired'; SQL='UPDATE loans SET copy_id=12 WHERE loan_id=4;'}
    )
    foreach ($case in $negativeCases) {
        # Every case gets a fresh in-memory database. Failure must match the intended constraint.
        $oldPreference = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        $output = ($baseline + $case.SQL) | & $sqlite ':memory:' 2>&1
        $code = $LASTEXITCODE
        $ErrorActionPreference = $oldPreference
        if ($code -eq 0 -or ($output -join "`n") -notmatch $case.Pattern) {
            throw ('Expected rejection failed: ' + $case.Name + "`n" + ($output -join "`n"))
        }
        Write-Host ('PASS rejects ' + $case.Name)
        $passed++
    }
    Write-Host ("Tests passed: $passed; failed: 0. Integrity: ok.")
} catch {
    Write-Error $_ -ErrorAction Continue
    exit 1
} finally { Pop-Location }
