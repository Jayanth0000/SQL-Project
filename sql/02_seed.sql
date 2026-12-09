BEGIN;
INSERT INTO authors VALUES (1,'Asha Rao'),(2,'Dev Sen'),(3,'Mira Das'),(4,'Ravi Shah'),(5,'Leena Roy');
INSERT INTO books VALUES
(1,'9780000000001','SQL Foundations','Databases',2023),
(2,'9780000000002','Practical Machine Learning','AI and ML',2024),
(3,'9780000000003','Java Problem Solving','Programming',2022),
(4,'9780000000004','Database Design Workshop','Databases',2025),
(5,'9780000000005','Python for Data Analysis','Data Science',2024),
(6,'9780000000006','Computer Networks Explained','Networks',2021),
(7,'9780000000007','Responsible AI Basics','AI and ML',2025),
(8,'9780000000008','Algorithms in Practice','Programming',2023);
INSERT INTO book_authors VALUES (1,1),(2,2),(2,3),(3,4),(4,1),(4,5),(5,3),(6,5),(7,2),(8,4);
INSERT INTO members VALUES
(1,'Anaya','anaya@example.test','2026-01-10',1),
(2,'Kabir','kabir@example.test','2026-02-12',1),
(3,'Meera','meera@example.test','2026-03-15',1),
(4,'Rohan','rohan@example.test','2026-04-20',1),
(5,'Sara','sara@example.test','2026-05-01',1),
(6,'Vikram','vikram@example.test','2026-05-10',0);
INSERT INTO copies VALUES
(1,1,'A1',0),(2,1,'A1',0),(3,2,'B1',0),(4,2,'B1',0),
(5,3,'C1',0),(6,3,'C1',0),(7,4,'A2',0),(8,5,'D1',0),
(9,6,'E1',0),(10,7,'B2',0),(11,8,'C2',0),(12,8,'STORE',1);
INSERT INTO loans VALUES
(1,1,1,'2026-11-01','2026-11-15','2026-11-14'),
(2,3,2,'2026-11-05','2026-11-19','2026-11-22'),
(3,5,3,'2026-11-10','2026-11-24','2026-11-24'),
(4,1,2,'2026-11-20','2026-12-04',NULL),
(5,3,1,'2026-11-25','2026-12-09',NULL),
(6,7,4,'2026-11-22','2026-12-06',NULL),
(7,8,3,'2026-12-01','2026-12-15',NULL),
(8,9,1,'2026-11-15','2026-11-29','2026-12-02'),
(9,10,2,'2026-12-02','2026-12-16',NULL),
(10,6,4,'2026-10-01','2026-10-15','2026-10-10');
INSERT INTO reservations VALUES
(1,1,3,'2026-12-05','WAITING'),(2,2,4,'2026-12-06','WAITING'),
(3,1,5,'2026-12-07','WAITING'),(4,3,1,'2026-11-01','FULFILLED');
COMMIT;
