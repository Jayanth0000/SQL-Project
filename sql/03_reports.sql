-- Reproducible demo date: 2026-12-09. Due today is not overdue.
.print '1. Book availability (includes books without loans)'
SELECT * FROM book_availability ORDER BY book_id;
.print '2. Authors per book: many-to-many JOIN'
SELECT b.title, group_concat(a.name, ', ') AS authors
FROM books b JOIN book_authors ba USING(book_id) JOIN authors a USING(author_id)
GROUP BY b.book_id ORDER BY b.book_id;
.print '3. Active loans and borrower details'
SELECT * FROM active_loans ORDER BY loan_id;
.print '4. Overdue open loans and estimated fine (2 demo currency units/day)'
WITH overdue AS (
 SELECT *, CAST(julianday('2026-12-09')-julianday(due_on) AS INTEGER) AS days_overdue
 FROM active_loans WHERE due_on < '2026-12-09'
)
SELECT loan_id, member_name, title, days_overdue, days_overdue*2 AS estimated_fine FROM overdue ORDER BY loan_id;
.print '5. Borrowing counts: members with at least two historical loans'
SELECT m.name, COUNT(l.loan_id) AS loans FROM members m JOIN loans l USING(member_id)
GROUP BY m.member_id HAVING COUNT(l.loan_id)>=2 ORDER BY loans DESC, m.name;
.print '6. Members who have never borrowed: NOT EXISTS'
SELECT m.name FROM members m WHERE NOT EXISTS (SELECT 1 FROM loans l WHERE l.member_id=m.member_id) ORDER BY m.member_id;
.print '7. Most borrowed books: CTE and window ranking, including ties'
WITH counts AS (
 SELECT b.book_id,b.title,COUNT(l.loan_id) AS borrow_count
 FROM books b LEFT JOIN copies c USING(book_id) LEFT JOIN loans l USING(copy_id)
 GROUP BY b.book_id
)
SELECT title,borrow_count,DENSE_RANK() OVER(ORDER BY borrow_count DESC) AS popularity_rank FROM counts ORDER BY popularity_rank,book_id;
.print '8. Waiting reservation queues: window function'
SELECT book_id,member_id,reserved_on,
 ROW_NUMBER() OVER(PARTITION BY book_id ORDER BY reserved_on,reservation_id) AS queue_position
FROM reservations WHERE status='WAITING' ORDER BY book_id,queue_position;
.print '9. Historical return timeliness'
SELECT COUNT(*) AS returned_loans,
 SUM(CASE WHEN returned_on<=due_on THEN 1 ELSE 0 END) AS on_time,
 SUM(CASE WHEN returned_on>due_on THEN 1 ELSE 0 END) AS late
FROM loans WHERE returned_on IS NOT NULL;
.print '10. Category inventory totals'
SELECT b.category,COUNT(c.copy_id) AS copies,
 SUM(CASE WHEN c.retired=1 THEN 1 ELSE 0 END) AS retired_copies
FROM books b LEFT JOIN copies c USING(book_id) GROUP BY b.category ORDER BY b.category;
.print '11. Members with above-average borrowing counts'
WITH counts AS (SELECT m.member_id,m.name,COUNT(l.loan_id) AS n FROM members m LEFT JOIN loans l USING(member_id) GROUP BY m.member_id)
SELECT name,n FROM counts WHERE n>(SELECT AVG(n) FROM counts) ORDER BY member_id;
.print '12. Indexed lookup query plan'
EXPLAIN QUERY PLAN SELECT * FROM loans WHERE member_id=1;
