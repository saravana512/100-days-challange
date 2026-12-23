CREATE TABLE marks (
    subject VARCHAR(50) NOT NULL,
    student_id INT NOT NULL,
    score INT,
    PRIMARY KEY (subject, student_id)
);

INSERT INTO marks (subject, student_id, score)
VALUES
    ('Maths', 101, 95),
    ('Maths', 102, 95),
    ('Maths', 103, 90),
    ('Maths', 104, 90),
    ('Maths', 105, 85),
    ('Maths', 106, 80),
    ('Maths', 107, NULL),

    ('Science', 101, 98),
    ('Science', 102, 92),
    ('Science', 103, 88),
    ('Science', 104, 88),
    ('Science', 105, 75),
    ('Science', 106, NULL),

    ('English', 101, 85),
    ('English', 102, 80),
    ('English', 103, NULL),
    
     ('Maths', 108, 100),
	 ('Science', 108, 99),
	 ('English', 108, 98);




// Compare row_number() vs dense_rank() for top 3 scores per subject

// row_number consider the exact position, so it will assign unique numbers even if there are ties
select * from (
	select *, row_number() over ( partition by subject order by score desc ) as sub
	from marks where score is not null 
) foo where sub <= 3


// dense_rank consider the rank, so it will assign the same number for ties
// but it will skip subsequent ranks accordingly
select * from (
	select *, dense_rank() over ( partition by subject order by score desc ) as sub
	from marks where score is not null 
) foo where sub <= 3