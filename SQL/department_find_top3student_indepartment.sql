CREATE TABLE departments (
    id INT PRIMARY KEY,
    department VARCHAR(50),
    student_name VARCHAR(100),
    score DECIMAL(4,2)
);

INSERT INTO departments (id, department, student_name, score) VALUES
(1, 'Computer Science', 'Arun', 3.75),
(2, 'Mechanical', 'Karthik', 3.40),
(3, 'Electrical', 'Vignesh', 3.90),
(4, 'Computer Science', 'Priya', 4.00),
(5, 'Civil', 'Divya', 3.20),
(6, 'Mechanical', 'Suresh', 3.65),
(7, 'Electrical', 'Anitha', 3.85),
(8, 'Civil', 'Ravi', 3.50),
(9, 'Computer Science', 'Meena', 3.95),
(10, 'Mechanical', 'Hari', 3.70),
(11, 'Mechanical', 'Karthik1', 3.41)
;

select * from (
select department, student_name, score, row_number() over(partition by department order by department) as rank from  departments order by department
) where rank <= 3