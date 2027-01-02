-- Table: Triangle

-- +-------------+------+
-- | Column Name | Type |
-- +-------------+------+
-- | x           | int  |
-- | y           | int  |
-- | z           | int  |
-- +-------------+------+
-- In SQL, (x, y, z) is the primary key column for this table.
-- Each row of this table contains the lengths of three line segments.
 

-- Report for every three line segments whether they can form a triangle.

-- Return the result table in any order.

-- The result format is in the following example.

 

-- Example 1:

-- Input: 
-- Triangle table:
-- +----+----+----+
-- | x  | y  | z  |
-- +----+----+----+
-- | 13 | 15 | 30 |
-- | 10 | 20 | 15 |
-- +----+----+----+
-- Output: 
-- +----+----+----+----------+
-- | x  | y  | z  | triangle |
-- +----+----+----+----------+
-- | 13 | 15 | 30 | No       |
-- | 10 | 20 | 15 | Yes      |
-- +----+----+----+----------+

-- Write your PostgreSQL query statement below
--Output:

-- Way 1: Using CASE statement to determine if the segments form a triangle
-- Each pair must add up to more than the remaining side. Equality is a straight line.
-- The original query uses int addition; Ways 2 and 3 avoid overflow with bigint.
select 
    *, case when z < x+y and y < x+z and x < y+z then 'Yes' else 'No' end as triangle 
        from triangle 
            where x is not null and y is not null and z is not null;

-- Way 2: Check only the longest side.
-- For positive side lengths, the other two inequalities are automatic: each of
-- those sums includes the longest side, so it exceeds the shorter side it is compared to.
-- Let m = greatest(x, y, z). The two shorter sides sum to x + y + z - m.
-- So x + y + z - m > m simplifies to x + y + z > 2 * m.
-- (13, 15, 30): 58 > 60 is false. (10, 20, 15): 45 > 40 is true.
-- (1, 2, 3): 6 > 6 is false because the sides form a straight line.
-- This uses one inequality instead of three, but both queries scan every row.
select
    x, y, z,
    case
        when x::bigint + y + z > 2::bigint * greatest(x, y, z) then 'Yes'
        else 'No'
    end as triangle
from triangle;

-- Way 3: Pick the longest side first, then add only the other two sides.
-- If x is at least as long as y and z, check y + z > x. Otherwise, check
-- whether y is at least as long as z; if so, test x + z > y. If not, z is longest.
-- Ties are safe: any of the tied longest sides gives the same result.
-- This replaces Way 2's total and multiplication with one addition per row,
-- but adds branches to choose the longest side. It is not necessarily faster.
select
    x, y, z,
    case
        when case
            when x >= y and x >= z then y::bigint + z > x
            when y >= z then x::bigint + z > y
            else x::bigint + y > z
        end then 'Yes'
        else 'No'
    end as triangle
from triangle;