# Library Management System — SQL Project

A CSE database mini project built with **SQLite and SQL**. It tracks books,
authors, physical copies, members, borrowing history, and reservation queues.
It includes working reports, integrity constraints, transaction examples,
and automated tests. All people, titles, ISBN-like identifiers, and email
addresses are synthetic demonstration data.

## Run on Windows

Requirements: Windows x64, Windows PowerShell 5.1 or newer, and internet access
for the first run. No database server, Python, or paid software is required.

From PowerShell:

```powershell
Set-Location 'C:\Projects\SQL Project'
.\test.bat
.\run.bat
```

From Git Bash:

```bash
cd '/c/Projects/SQL Project'
./test.bat
./run.bat
```

The first run downloads the pinned SQLite **3.55.0** Windows x64 tools archive
from sqlite.org, checks its pinned SHA-256 digest, and extracts only sqlite3.exe
into the ignored `tools/` directory. It does not install software globally.
The scripts use PowerShell's process-level execution-policy option; no persistent
execution-policy setting is changed. If organizational policy blocks scripts,
use an approved SQLite installation and the manual commands below.

`run.bat` creates `data/library.db` if absent and prints all 12 reports plus a
transaction demonstration. Subsequent runs preserve the existing database.
The demonstration transaction is rolled back. Your own committed changes remain.

```powershell
.\run.bat -Interactive  # SQL prompt; use .quit to leave
.\run.bat -ResetDemo    # explicitly replace library.db with fresh sample data
```

Reset is intended only for this demo database and discards its current contents.
Back up your own changes before using it. Tests always use separate in-memory
databases and never alter `data/library.db`. Scripts work from other working
directories and paths containing spaces.

## Structure

```text
sql/01_schema.sql       tables, keys, indexes, triggers, views
sql/02_seed.sql         fictional sample records
sql/03_reports.sql      12 SQLite CLI report queries
sql/04_transactions.sql checkout, return, reservation CRUD, rollback
scripts/get-sqlite.ps1  pinned portable tool download
tests/assertions.sql   SQL assertions, rollback checks, integrity checks
tests/test.ps1         test runner and expected constraint failures
run.ps1                build or open the demo and run reports
run.bat, test.bat       Windows entry points
tools/, data/*.db       generated files, excluded from Git
```

## Database design

| Table | Purpose | Main relationships |
|---|---|---|
| authors | Author names | Many authors can write many books |
| books | Title, identifier, category, year | One book can have many copies |
| book_authors | Author/book junction | Composite key prevents repeated authorship |
| members | Borrower details and membership state | One member can have many loans |
| copies | Individual physical books and shelf | References books |
| loans | Borrowing dates and return history | References copies and members |
| reservations | Waiting, fulfilled, cancelled requests | References books and members |

```mermaid
erDiagram
    authors ||--o{ book_authors : writes
    books ||--o{ book_authors : credits
    books ||--o{ copies : has
    copies ||--o{ loans : borrowed_as
    members ||--o{ loans : borrows
    books ||--o{ reservations : requested
    members ||--o{ reservations : places
```

The schema separates book descriptions from physical copies and borrowing
history. Authors use a junction table rather than comma-separated values.
Availability is derived in a view, so it cannot become inconsistent with a
separately stored available-count column. This demonstrates normalization
through separation of entities and elimination of redundant derived data.

## SQL skills demonstrated

- DDL: CREATE TABLE, VIEW, INDEX, and TRIGGER.
- DML: INSERT, UPDATE, DELETE, and SELECT.
- Primary, composite, unique, and foreign keys.
- NOT NULL and CHECK constraints, including real calendar-date validation.
- INNER JOIN, LEFT JOIN, GROUP BY, HAVING, CASE, and aggregates.
- Subqueries, NOT EXISTS, common table expressions, and window functions.
- Partial unique indexes for active borrowing and waiting reservations.
- BEGIN IMMEDIATE, SAVEPOINT, COMMIT, and ROLLBACK.
- EXPLAIN QUERY PLAN to inspect indexed lookups.

## Rules and validation

Foreign keys must be enabled **on every SQLite connection**. All supplied
scripts do so. A missing referenced member or book is rejected. Referenced
records cannot be deleted without resolving their dependent records.

Each physical copy can have at most one open loan. Triggers reject inserting
or updating an open loan to an inactive member or retired copy. Returning a
book changes its returned date; it does not delete history. Retired copies
are excluded from availability. A member can have only one WAITING reservation
per title. Emails are unique without regard to letter case.

Dates use ISO `YYYY-MM-DD`, with due dates no earlier than borrowing and
return dates no earlier than borrowing. Identifiers are checked for 13 digits;
they are fictional and are not validated against the ISBN checksum algorithm.
Email checking is deliberately basic, not complete address validation.

## Reports and measured demo results

Reports use a fixed **2026-12-09** reference date for reproducibility. A loan due
on that date is not overdue. Replace the fixed date with `date('now')` for a
live UTC-date report, or provide an explicit local business date as needed.

| Report | Observed result from seed data |
|---|---|
| Inventory and availability | 8 books, 12 copies, 6 available copies |
| Authors per title | 2 titles have multiple authors |
| Active borrowing | 5 open loans |
| Overdue loans | 2 loans, 5 and 3 days overdue |
| Estimated fine | 16 demo currency units at 2 units/day |
| Frequent borrowers | 4 members have at least 2 loans |
| Members without loans | Sara and Vikram |
| Popularity ranking | 3 titles tied for first, with 2 loans each |
| Reservation queues | 3 waiting requests |
| Return timeliness | 3 on time, 2 late |
| Inventory by category | Includes retired inventory separately |
| Above-average borrowers | Anaya, Kabir, Meera, Rohan |
| Query plan | Uses the loans_by_member index |

The fine is a report calculation, not a payment ledger. Closed late loans are
reported separately from outstanding overdue loans. Nothing is billed.

The transaction demonstration temporarily checks out a free copy, shows its
availability dropping from 1 to 0, returns it to restore availability to 1,
then rolls back. It also demonstrates inserting, cancelling, and deleting a
temporary reservation. The seeded database remains unchanged.

## Verification

**34 automated checks passed, 0 failed**, using SQLite 3.55.0 through Windows
PowerShell. SQL assertions verify report totals, boundaries such as due today,
availability of unstocked books, checkout/return effects, and rollback.
Fourteen separate negative cases verify that invalid operations are rejected
by the intended constraint or trigger. Each negative case uses fresh data.
`PRAGMA integrity_check` returns `ok`; `PRAGMA foreign_key_check` is empty.

Tests include duplicate identifiers, double checkout, unknown references,
inactive borrowers, retired copies, impossible dates, reversed dates,
duplicate waiting requests, duplicate email casing, and referenced deletion.

## Manual SQLite usage

From the project root, after obtaining the SQLite CLI:

```text
sqlite3 data/manual-demo.db
.bail on
PRAGMA foreign_keys=ON;
.read sql/01_schema.sql
.read sql/02_seed.sql
.headers on
.mode column
.read sql/03_reports.sql
.read sql/04_transactions.sql
.quit
```

Use a new empty database for schema creation; the schema deliberately fails
on existing tables rather than hiding an incompatible database.
Dot commands such as `.read`, `.print`, and `.mode` belong to the SQLite CLI.
The schema, seed, and transaction DDL/DML can also be executed through a SQLite
driver. Report dot commands must be removed when using a GUI query editor.
SQLite-specific syntax requires changes before use with MySQL or SQL Server.

Example interactive query:

```sql
SELECT member_name, title, due_on
FROM active_loans
WHERE due_on < '2026-12-09'
ORDER BY due_on;
```

## Limitations and improvements

This is an educational local database, not a deployed library service. There
is no login system, GUI, automatic reservation fulfilment, renewal policy,
holiday calendar, maximum-loan rule, or monetary payment handling. It does not
prevent deactivating a member who still has a loan; existing obligations stay
recorded. Retiring an already borrowed copy does not automatically close its
loan. Those administration policies belong in a future workflow. Production
use would require access controls, backups, migration scripts, and broader
concurrency and scale testing. The current scripts do not provide those.

## Viva questions

1. **Why separate books and copies?** A title describes a work; each physical
   copy has its own borrowing history and availability.
2. **Why use a junction table?** A book can have several authors, and an author
   can write several books. The junction represents that many-to-many relationship.
3. **Why a partial unique index on loans?** Historical borrowing can repeat a
   copy, but only one record for that copy may have a NULL returned date.
4. **What does a transaction provide?** Related changes succeed together or can
   be rolled back together; a partially completed checkout need not remain.
5. **Why use LEFT JOIN for inventory?** It keeps books that have no copies or
   loans in the results instead of dropping them.

## Publication

Repository: https://github.com/Jayanth0000/SQL-Project

Only source, fictional sample data, documentation, and tests are tracked.
Downloaded tools and generated databases are excluded. No project license has
been selected; public visibility alone does not grant an open-source license.
