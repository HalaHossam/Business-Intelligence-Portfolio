
--[create table sales]
create table sales (
transaction_id varchar(15),
customer_id varchar(15),
customer_name varchar(30),
customer_age int,
gender varchar(15),
product_id varchar(15),
product_name varchar(15),
product_category varchar(15),
quantiy int,
price float,
payment_mode varchar(15),
purchase_date date,
time_of_purchase time,
status varchar(15)
);
select * from sales;


--[ import data into it from csv file]
set dateformat dmy
Bulk insert sales
from'C:\Users\EGYP STORE\Desktop\sales_store.csv'with(
firstrow=2,
fieldterminator=',',
rowterminator='\n'
);


--[ create acopy of rable sales(sales2) to perform data cleaning]
select * into sales2 from sales
select * from sales
select * from sales2

--get table sales2 data
EXEC sp_help 'sales2';  


--[data cleaning]

--(1)data cleaning/null value detection
select count(*) from sales2 where transaction_id is null;

select * from sales2 where transaction_id is null or customer_id is null or customer_name is null or customer_age is null or gender is null or
product_id is null or product_name is null or product_category is null or quantity is null or price is null 
or payment_mode is null or purchase_date is null or time_of_purchase is null  or status is null ;

--(2)data cleaning/Null value handlling

 --delete null values
delete from sales2 where transaction_id is null; 


-- delete duplicate data
--check if there are duplicate data or not 
SELECT
    transaction_id,
    COUNT(*) AS duplicate_count FROM Sales2
GROUP BY transaction_id
HAVING COUNT(*) > 1;

--(3)data cleaning/duplicate removal
WITH CTE AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY
                transaction_id,
                customer_id,
                customer_name,
                customer_age,
                gender,
                product_id,
                product_name,
                product_category,
                quantiy,
                price,
                payment_mode,
                purchase_date,
                time_of_purchase,
                status
            ORDER BY (SELECT NULL)
        ) AS rn
    FROM Sales2
)
DELETE FROM CTE
WHERE rn > 1;


--(4)data cleaning/column renaming
EXEC sp_rename 'sales2.quantiy','quantity','COLUMN';


--(5)data cleaning/update data values(missing values imputation)
update sales2 set customer_id='CUST9494' where transaction_id='TXN977900';
update sales2 set customer_id='CUST1401' where transaction_id='TXN985663';
update sales2 set customer_name='john core' where transaction_id='TXN432798';
update sales2 set customer_age='31' where transaction_id='TXN432798';
update sales2 set gender='male' where transaction_id='TXN432798';


--(6)data cleaning/standardization
update sales2 set gender='M' where gender='male';
update sales2 set gender='F' where gender='female';

--(7)data cleaning/value mpping
update sales2 set payment_mode='CC' where payment_mode='Credit Card';
update sales2 set payment_mode='DC' where payment_mode='Debit Card';


select * from sales2



--[Dala analysis]
--(1)what are the top 5 most selling prosucts by quantity?
select top 5 product_name,sum(quantity)  total_sold_products 
from sales2
where status='delivered'
group by product_name 
order by total_sold_products desc;

--which products are most in demand?(bussiness prolem)
--Help priotrize stock and boost sales through targeted promotions(bussiness impact)

---------------------------------------------------------------------------------------------------------------------
--(2)which products are most frequently cancelled?
select top 5 product_name, count(*) total_cancelled_products 
from sales2
where status='cancelled'
group by product_name 
order by total_cancelled_products desc;

--frequent cancallations affect revenue and customer trust(bussiness prolem)
--identify poor_performing product to improve quality or remove the catalog(bussiness impact)


---------------------------------------------------------------------------------------------------------------------
--(3)what time of the day has the highest number of purchases?

WITH Sales_Time AS (
    SELECT
        CASE
            WHEN DATEPART(HOUR, time_of_purchase) BETWEEN 0 AND 5
                THEN 'Night'
            WHEN DATEPART(HOUR, time_of_purchase) BETWEEN 6 AND 11
                THEN 'Morning'
            WHEN DATEPART(HOUR, time_of_purchase) BETWEEN 12 AND 17
                THEN 'Afternoon'
            ELSE 'Evening'
        END AS time_of_day
    FROM Sales2
)

SELECT
    time_of_day, COUNT(*) AS total_orders
FROM Sales_Time
GROUP BY time_of_day
ORDER BY total_orders DESC;

--bussiness problem(solved): find peak sales times
--bussiness impact:optimize sraffing, promotions and derver loads


---------------------------------------------------------------------------------------------------------------------
--(4)who are the top 5 highest spending customers ?
select top 5 customer_name, concat(format(sum(price*quantity),'N2'),' EGP' )as customers_total_spend 
from sales2
group by customer_name
order by sum(price*quantity)  desc;

--bussiness problem(solved): identify vip customers
--bussiness impact:personalized offers ,loyality rewards and retention


---------------------------------------------------------------------------------------------------------------------
--(5)which product categories generate the highest revenue ?

select top 5 product_category, concat(format(sum(price*quantity),'N2'),' EGP' )as revenue
from sales2
group by product_category
order by sum(price*quantity)  desc;

--bussiness problem(solved): identify vip top performeing product categories
--bussiness impact:Refine product strategy, supply chain, and promotional activities, allowing the business to invest more in high-margin or high-demand product categories.

---------------------------------------------------------------------------------------------------------------------
--(6) What is the return / cancellation rate per product category?

SELECT product_category,
format(
 count(
    CASE
      WHEN status ='Returned' THEN 1
        END)
        *100.0/count(*)
        ,'N2')+ ' %' as return_rate
         FROM Sales2
          GROUP BY product_category
           order by return_rate desc


SELECT product_category,
format(
 count(
    CASE
      WHEN status ='cancelled' THEN 1
        END)
        *100.0/count(*)
        ,'N0')+ ' %' as cancel_rate
         FROM Sales2
          GROUP BY product_category
            order by cancel_rate desc;


--Business Problem:Monitor customer dissatisfaction across product categories.
--Business Impact:Reduce returns, improve product descriptions and customer expectations, and help identify and resolve product or logistics issues.

---------------------------------------------------------------------------------------------------------------------
--(7) What is the most preffered payment mode?


select payment_mode, count(payment_mode)as total_pm_count
from sales2
group by payment_mode
order by  total_pm_count desc;

--Business Problem:**Business Problem:Understand which payment methods customers prefer.
--Business Impact:Streamline payment processing and prioritize the most popular payment methods.

---------------------------------------------------------------------------------------------------------------------
--(8) how does age groups affect purchasing behaviours?(relationship between age and behaviour)

with age_groups as (
SELECT
        price, quantity,
        customer_id,
case 
 when customer_age < 18 then 'Under 18'
 when customer_age between 18 and 25 then '18-25'
 when customer_age between 26 and 25 then '26-35'
 when customer_age between 36 and 45 then '36-45'
 when customer_age between 46 and 56 then '46-56'
   else '+57'
     end as customer_age
     from sales2
)


SELECT
customer_age,
    concat(format(sum(price*quantity),'N2'),' EGP' )  AS total_revenue,
  concat(format(AVG(price*quantity),'N2'),' EGP' ) AS avg_purchase_value
FROM age_groups
GROUP BY customer_age
order by sum(price*quantity) desc;





--Business Problem:Understand customer demographics.
--Business Impact:Enable targeted marketing and product recommendations based on age groups.
---------------------------------------------------------------------------------------------------------------------
--(9) What is the monthely sales trend?/How do sales change over time?

SELECT
    YEAR(purchase_date) AS sales_year,
    MONTH(purchase_date) AS sales_month,
    concat(format(sum(price*quantity),'N2'),' EGP' ) AS monthly_sales,
    count(quantity) as total_quantity
FROM Sales2
GROUP BY
    YEAR(purchase_date),MONTH(purchase_date)
ORDER BY
    sales_year,sales_month;



--Business Problem:Sales fluctuations go unnoticed.
--Business Impact:Plan inventory and marketing according to seasonal trends.
---------------------------------------------------------------------------------------------------------------------
--(10) Are certain genders buying more specific product categories?

select 
product_category,
gender,
  count(product_category) AS count_categories

    FROM sales2
    GROUP BY gender,product_category;
    

/*
-- Count purchases for each gender within each product category
WITH gender_category AS (
    SELECT
        product_category,
        gender,
        COUNT(*) AS purchase_count
    FROM Sales2
    GROUP BY product_category, gender
),

-- Calculate total purchases for each category across all genders
category_totals AS (
    SELECT
        product_category,
        gender,
        purchase_count,
        SUM(purchase_count) OVER (
            PARTITION BY product_category
        ) AS total_category_purchases
    FROM gender_category
),

-- Calculate each gender's percentage and rank them within each category
gender_ranking AS (
    SELECT
        product_category,
        gender,
        purchase_count,
       format((100.0 * purchase_count / total_category_purchases),'N2')+ ' %' AS percentage,
        ROW_NUMBER() OVER (
            PARTITION BY product_category
            ORDER BY purchase_count DESC
        ) AS gender_rank
    FROM category_totals
)

-- Return only the gender with the highest purchases in each category
SELECT
    product_category,
    gender AS most_purchasing_gender,
    purchase_count,
    percentage
FROM gender_ranking
WHERE gender_rank = 1
ORDER BY percentage DESC;
*/


--Business Problem(solved):Gender-based product preferences.
--Business Impact:Personalized ads and gender-focused campaigns.