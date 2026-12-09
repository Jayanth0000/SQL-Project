PRAGMA foreign_keys = ON;
BEGIN;
CREATE TABLE authors (
    author_id INTEGER PRIMARY KEY,
    name TEXT NOT NULL CHECK(length(trim(name)) > 0)
);
CREATE TABLE books (
    book_id INTEGER PRIMARY KEY,
    isbn TEXT NOT NULL UNIQUE CHECK(length(isbn) = 13 AND isbn NOT GLOB '*[^0-9]*'),
    title TEXT NOT NULL CHECK(length(trim(title)) > 0),
    category TEXT NOT NULL,
    publication_year INTEGER NOT NULL CHECK(publication_year BETWEEN 1000 AND 2100)
);
CREATE TABLE book_authors (
    book_id INTEGER NOT NULL REFERENCES books(book_id),
    author_id INTEGER NOT NULL REFERENCES authors(author_id),
    PRIMARY KEY(book_id, author_id)
);
CREATE TABLE members (
    member_id INTEGER PRIMARY KEY,
    name TEXT NOT NULL CHECK(length(trim(name)) > 0),
    email TEXT NOT NULL COLLATE NOCASE UNIQUE CHECK(email LIKE '%_@_%._%'),
    joined_on TEXT NOT NULL CHECK(date(joined_on, '+0 days') IS NOT NULL AND date(joined_on, '+0 days') = joined_on),
    active INTEGER NOT NULL DEFAULT 1 CHECK(active IN (0,1))
);
CREATE TABLE copies (
    copy_id INTEGER PRIMARY KEY,
    book_id INTEGER NOT NULL REFERENCES books(book_id),
    shelf TEXT NOT NULL,
    retired INTEGER NOT NULL DEFAULT 0 CHECK(retired IN (0,1))
);
CREATE TABLE loans (
    loan_id INTEGER PRIMARY KEY,
    copy_id INTEGER NOT NULL REFERENCES copies(copy_id),
    member_id INTEGER NOT NULL REFERENCES members(member_id),
    borrowed_on TEXT NOT NULL CHECK(date(borrowed_on, '+0 days') IS NOT NULL AND date(borrowed_on, '+0 days') = borrowed_on),
    due_on TEXT NOT NULL CHECK(date(due_on, '+0 days') IS NOT NULL AND date(due_on, '+0 days') = due_on AND due_on >= borrowed_on),
    returned_on TEXT CHECK(returned_on IS NULL OR (date(returned_on, '+0 days') IS NOT NULL AND date(returned_on, '+0 days') = returned_on AND returned_on >= borrowed_on))
);
CREATE UNIQUE INDEX one_active_loan_per_copy ON loans(copy_id) WHERE returned_on IS NULL;
CREATE INDEX loans_by_member ON loans(member_id);
CREATE INDEX copies_by_book ON copies(book_id);
CREATE INDEX authors_by_author ON book_authors(author_id);
CREATE TABLE reservations (
    reservation_id INTEGER PRIMARY KEY,
    book_id INTEGER NOT NULL REFERENCES books(book_id),
    member_id INTEGER NOT NULL REFERENCES members(member_id),
    reserved_on TEXT NOT NULL CHECK(date(reserved_on, '+0 days') IS NOT NULL AND date(reserved_on, '+0 days') = reserved_on),
    status TEXT NOT NULL DEFAULT 'WAITING' CHECK(status IN ('WAITING','FULFILLED','CANCELLED'))
);
CREATE UNIQUE INDEX one_waiting_reservation ON reservations(book_id, member_id) WHERE status = 'WAITING';
CREATE TRIGGER loan_insert_policy BEFORE INSERT ON loans
WHEN NEW.returned_on IS NULL
BEGIN
    SELECT RAISE(ABORT, 'Member is inactive') WHERE (SELECT active FROM members WHERE member_id = NEW.member_id) = 0;
    SELECT RAISE(ABORT, 'Copy is retired') WHERE (SELECT retired FROM copies WHERE copy_id = NEW.copy_id) = 1;
END;
CREATE TRIGGER loan_update_policy BEFORE UPDATE OF copy_id, member_id, returned_on ON loans
WHEN NEW.returned_on IS NULL
BEGIN
    SELECT RAISE(ABORT, 'Member is inactive') WHERE (SELECT active FROM members WHERE member_id = NEW.member_id) = 0;
    SELECT RAISE(ABORT, 'Copy is retired') WHERE (SELECT retired FROM copies WHERE copy_id = NEW.copy_id) = 1;
END;
CREATE VIEW book_availability AS
SELECT b.book_id, b.title,
       COUNT(c.copy_id) AS total_copies,
       COALESCE(SUM(CASE WHEN c.copy_id IS NOT NULL AND c.retired = 0 AND l.loan_id IS NULL THEN 1 ELSE 0 END), 0) AS available_copies
FROM books b
LEFT JOIN copies c ON c.book_id = b.book_id
LEFT JOIN loans l ON l.copy_id = c.copy_id AND l.returned_on IS NULL
GROUP BY b.book_id, b.title;
CREATE VIEW active_loans AS
SELECT l.loan_id, l.member_id, m.name AS member_name, b.title, l.borrowed_on, l.due_on
FROM loans l JOIN members m ON m.member_id=l.member_id
JOIN copies c ON c.copy_id=l.copy_id JOIN books b ON b.book_id=c.book_id
WHERE l.returned_on IS NULL;
COMMIT;
