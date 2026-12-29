-- Find consecutive numbers in the logs table
 -- LAg used to find the previous number in the sequence
 -- LEAD used to find the next number in the sequence
 -- The query finds numbers that are consecutive in the logs table


-- Write your PostgreSQL query statement below
select distinct num as ConsecutiveNums from (select 
    num, 
    LAG(num) Over(order by id ) as previous_num,
    LEAD(num) Over( order by id ) as next_num
from logs 
) foo where num = previous_num and num = next_num