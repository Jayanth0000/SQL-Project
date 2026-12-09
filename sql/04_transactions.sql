-- Demonstrate checkout + return atomically; ROLLBACK preserves the seeded demo.
PRAGMA foreign_keys=ON;
BEGIN IMMEDIATE;
INSERT INTO loans(loan_id,copy_id,member_id,borrowed_on,due_on)
VALUES(100,2,5,'2026-12-09','2026-12-23');
SELECT 'During checkout' AS stage, available_copies FROM book_availability WHERE book_id=1;
UPDATE loans SET returned_on='2026-12-10' WHERE loan_id=100;
SELECT 'After return' AS stage, available_copies FROM book_availability WHERE book_id=1;
-- CRUD on a temporary reservation, also contained in this transaction.
INSERT INTO reservations VALUES(100,8,5,'2026-12-09','WAITING');
UPDATE reservations SET status='CANCELLED' WHERE reservation_id=100;
DELETE FROM reservations WHERE reservation_id=100;
ROLLBACK;
SELECT 'After rollback: demo loan count' AS stage, COUNT(*) AS count FROM loans WHERE loan_id=100;
