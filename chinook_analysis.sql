use chinook;

-- Q1. Does any table have missing values or duplicates? If yes how
-- would you handle it ?

SELECT * FROM album; --  there are no null and duplicate values present in this table

SELECT * FROM artist; -- there are no null and duplicate values present in this table

SELECT COUNT(*)    -- there are total 47 null values in fax column are present 
FROM customer
WHERE fax IS NULL;

SELECT COUNT(*) -- there are total 29 null values in state column are present 
FROM customer
WHERE state IS NULL;

SELECT COUNT(*)   -- there are total 4 null values in postal_code column are present 
FROM customer
WHERE postal_code IS NULL;

SELECT COUNT(*)    -- there are total 49 null values in company column are present
FROM customer  
WHERE company IS NULL;



SELECT COUNT(*)  
FROM employee 
WHERE reports_to IS NULL; -- there is 1 null  value in reports_to column

SELECT * FROM genre; -- there are no null and duplicate values

SELECT * FROM invoice; -- there are no null and duplicate values

SELECT * FROM invoice_line; -- there are no null and duplicate values

SELECT * FROM media_type; -- there are no null and duplicate values

SELECT * FROM playlist; -- no null and duplicate values

SELECT * FROM playlist_track; -- no null and duplicate values

SELECT count(*) -- there  are 978 null values in column composer from track table
FROM track
WHERE composer IS NULL;

-- In sql null values can be handle through coalesce function 
-- but it also depends upon on how we handle the null values like 
-- we can replace it by median or mode based on the requirement and column data type


-- Q2. Find the top-selling tracks and top artist in the USA and identify
-- their most famous genres.
With top_selling_track_artist_genre as (
SELECT
  tr.name AS track_name,
  ar.name AS artist_name,
  g.name AS genre_name,
  SUM(tr.unit_price * il.quantity) AS revenue,
  SUM(il.quantity) AS quantity_sold
FROM invoice iv
 JOIN invoice_line il ON iv.invoice_id = il.invoice_id
 JOIN track tr ON il.track_id = tr.track_id
JOIN album al ON tr.album_id = al.album_id
 JOIN artist ar ON al.artist_id = ar.artist_id
 JOIN genre g ON tr.genre_id = g.genre_id
WHERE iv.billing_country = 'USA'
GROUP BY tr.track_id, tr.name,ar.artist_id, ar.name,g.genre_id, g.name
ORDER BY revenue DESC
LIMIT 10
)
SELECT track_name as top_tracks,artist_name as top_artists,genre_name as top_genres,revenue,quantity_sold
FROM top_selling_track_artist_genre;

-- Q3. What is the customer demographic breakdown (age, gender,
-- location) of Chinook's customer base?

SELECT COUNT(distinct country) as total_countries
FROM customer
WHERE country IS NOT NULL;

SELECT country,COUNT(customer_id) as total_cust_across_countrys
FROM customer
GROUP BY country
ORDER BY total_cust_across_countrys desc
limit 10; 

SELECT COUNT(distinct city) as total_citys 
FROM customer 
WHERE city IS NOT NULL;

SELECT city,country,COUNT(customer_id) as total_cust_across_city_with_their_coutries
FROM customer
GROUP BY city,country
ORDER BY total_cust_across_city_with_their_coutries desc
limit 10;

-- Q4. Calculate the total revenue and number of invoices for each
-- country, state, and city

SELECT iv.billing_country as country
,iv.billing_state as state,iv.billing_city as city,
COUNT(distinct iv.invoice_id) as total_no_of_invoices,
SUM(inl.quantity * inl.unit_price) as total_revenue
FROM customer c
LEFT JOIN invoice iv
ON c.customer_id = iv.customer_id
LEFT JOIN invoice_line inl
ON iv.invoice_id = inl.invoice_id
GROUP BY iv.billing_country,iv.billing_state,iv.billing_city
ORDER BY total_revenue desc;


-- Q5. Find the top 5 customers by total revenue in each country
With mycte as (
SELECT c.first_name,c.last_name,iv.billing_country as country,SUM(inl.quantity * inl.unit_price) as total_revenue,
DENSE_RANK() OVER(PARTITION BY billing_country ORDER BY SUM(inl.quantity * inl.unit_price) desc) as rnk
FROM customer c
JOIN invoice iv
ON c.customer_id = iv.customer_id
JOIN invoice_line inl
ON inl.invoice_id = iv.invoice_id
GROUP BY c.customer_id,c.first_name,iv.billing_country
)

SELECT country,first_name,last_name
FROM mycte 
WHERE rnk <= 5;

-- Q6. Identify the top-selling track for each customer


WITH cte as (
SELECT c.first_name,c.last_name,t.name as track_name,SUM(inl.quantity) as total_quantity
FROM customer c
LEFT JOIN invoice iv
ON c.customer_id = iv.customer_id
LEFT JOIN invoice_line inl
ON inl.invoice_id = iv.invoice_id
LEFT JOIN track t
ON t.track_id = inl.track_id
GROUP BY c.first_name,c.last_name,t.name
ORDER BY SUM(inl.quantity) desc
)
SELECT first_name,last_name,track_name
FROM cte;


-- Q7. Are there any patterns or trends in customer purchasing behavior
-- (e.g., frequency of purchases, preferred payment methods,
-- average order value)?
WITH mycte as (
SELECT iv.customer_id,invoice_id,DATE(invoice_date) as invoice_date
FROM invoice iv
),
mycte2 as ( 
SELECT customer_id,invoice_id,invoice_date,LEAD(invoice_date) OVER(PARTITION BY customer_id ORDER BY invoice_date) as next_purchase,
DATEDIFF(LEAD(invoice_date) OVER(PARTITION BY customer_id ORDER BY invoice_date),invoice_date) as gap_days
FROM mycte 
)
-- SELECT customer_id,ROUND(AVG(gap_days),2) as avg_days_between_purchases
-- FROM mycte2 
-- WHERE gap_days IS NOT NULL
-- GROUP BY customer_id
-- ORDER BY avg_days_between_purchases
-- limit 10;

-- SELECT customer_id,COUNT(invoice_id) as total_purchases
-- FROM mycte 
-- GROUP BY customer_id
-- ORDER BY customer_id
-- limit 10;

SELECT customer_id,ROUND(AVG(total),2) as avg_order_value
FROM invoice 
GROUP BY customer_id
ORDER BY customer_id;

-- Q8. What is the customer churn rate?
WITH start_customers AS (
    SELECT DISTINCT customer_id
    FROM invoice
    WHERE invoice_date BETWEEN '2017-01-01' AND '2017-06-30'
),
end_customers AS (
    SELECT DISTINCT customer_id
    FROM invoice
    WHERE invoice_date BETWEEN '2020-06-01' AND '2020-12-31'
)
SELECT 
    (COUNT(*) * 100.0 / (SELECT COUNT(*) FROM start_customers)) AS churn_rate
FROM start_customers s
LEFT JOIN end_customers e
    ON s.customer_id = e.customer_id
WHERE e.customer_id IS NULL;  


-- Q9. Calculate the percentage of total sales contributed by each 
-- genre in the USA and identify the best-selling genres and artists.
WITH genre_sales as (
SELECT  g.genre_id,g.name as genre_name,SUM(inl.quantity * inl.unit_price) as total_sales
FROM genre g
LEFT JOIN track t
ON g.genre_id = t.genre_id
LEFT JOIN invoice_line inl
ON t.track_id = inl.track_id
LEFT JOIN invoice iv
ON inl.invoice_id = iv.invoice_id
WHERE iv.billing_country = 'USA'
GROUP BY g.genre_id,g.name
),
pct_of_sales as (
SELECT genre_id,genre_name,total_sales,ROUND((100.0 * total_sales /  (SELECT SUM(total_sales) FROM genre_sales)) ,2) as pct_of_sales
FROM genre_sales
),
artist_sales as (
SELECT p.genre_id, p.genre_name,ar.name as artist_name,SUM(inl.quantity * inl.unit_price) as artist_sales
FROM pct_of_sales p
JOIN track t
ON p.genre_id = t.genre_id
JOIN invoice_line inl
ON inl.track_id = t.track_id
JOIN invoice iv
ON iv.invoice_id = inl.invoice_id
JOIN album a 
ON a.album_id = t.album_id
JOIN artist ar
ON ar.artist_id = a.artist_id
WHERE iv.billing_country = 'USA'
GROUP BY p.genre_id,ar.artist_id
),
final_data as ( 
SELECT p.genre_name,a.artist_name,p.total_sales,p.pct_of_sales,a.artist_sales,ROW_NUMBER() OVER(PARTITION BY p.genre_id ORDER BY artist_sales desc) as rn
FROM pct_of_sales p
JOIN artist_sales a
ON p.genre_id = a.genre_id
)

SELECT genre_name,artist_name,total_sales,pct_of_sales,artist_sales
FROM final_data
WHERE rn = 1;


-- Q10. Find customers who have purchased tracks from at least 3 different genres

SELECT CONCAT(first_name,' ',last_name) as customer_name,count_distinct_genres
FROM (
SELECT c.first_name,c.last_name,COUNT(distinct g.genre_id) as count_distinct_genres
FROM customer c
JOIN invoice iv
ON c.customer_id = iv.customer_id
JOIN invoice_line inl
ON inl.invoice_id = iv.invoice_id
JOIN track t 
ON t.track_id = inl.track_id
JOIN genre g
ON g.genre_id = t.genre_id
GROUP BY c.first_name,c.last_name
HAVING COUNT(distinct g.genre_id) >=3
ORDER BY count_distinct_genres desc
) as final_date;

-- Q11. Rank genres based on their sales performance in the USA
WITH genre_sales_in_USA as (
SELECT g.genre_id,g.name as genre_name,SUM(inl.quantity * inl.unit_price) as total_sales
FROM genre g
LEFT JOIN track t
ON g.genre_id = t.genre_id
LEFT JOIN invoice_line inl
ON inl.track_id = t.track_id
LEFT JOIN invoice iv
ON inl.invoice_id = iv.invoice_id
WHERE iv.billing_country = 'USA'
GROUP BY g.genre_id,g.name
)

SELECT genre_name,RANK() OVER(ORDER BY total_sales desc) as rnk
FROM genre_sales_in_USA;

-- Q12. Identify customers who have not made a purchase in the last 3 months
With latest_date_customer as (
SELECT c.customer_id,c.first_name,c.last_name,MAX(DATE(invoice_date)) as latest_date
FROM customer c
JOIN invoice iv
ON c.customer_id = iv.customer_id
GROUP BY c.customer_id,c.first_name,c.last_name
),
currentt_date as (
SELECT MAX(DATE(invoice_date))  as current_datee
FROM invoice 
),
final_data as  (
SELECT CONCAT(first_name," ",last_name) as customer_name
FROM latest_date_customer
WHERE latest_date < DATE_SUB((SELECT current_datee FROM currentt_date), INTERVAL 3 MONTH)
)
SELECT COUNT(customer_name) as total_inactive_customers_in_last3_months
FROM final_data;


-- Subjective Questions 

-- Q1. Recommend the three albums from the new record label that should be prioritised 
-- for advertising and promotion in the USA based on genre sales analysis.
With mycte as (
SELECT g.genre_id,g.name as genre_name,SUM(inl.quantity * inl.unit_price) as genre_sales,
DENSE_RANK() OVER(ORDER BY SUM(inl.quantity * inl.unit_price) desc) as rnk
FROM genre g
JOIN track t
ON g.genre_id = t.genre_id
JOIN invoice_line inl
ON t.track_id = inl.track_id
JOIN album a
ON a.album_id = t.album_id
GROUP BY g.genre_id
),
mycte2 as (
SELECT genre_id,genre_name,genre_sales
FROM mycte 
WHERE rnk = 1
)
SELECT ct2.genre_name,a.title as album_title
FROM mycte2 ct2
JOIN track t
ON ct2.genre_id = t.genre_id
JOIN invoice_line inl
ON inl.track_id = t.track_id
JOIN album a
ON t.album_id = a.album_id
GROUP BY ct2.genre_name,a.album_id
ORDER BY SUM(inl.quantity * inl.unit_price) desc
limit 3 ;

-- 2. Determine the top-selling genres in countries other than the USA
-- and identify any commonalities or differences.
WITH genres_From_countries_not_USA as (
SELECT g.genre_id,g.name as genre_name,iv.billing_country as country,SUM(inl.quantity * inl.unit_price) as total_revenue
FROM genre g
JOIN track t
ON g.genre_id = t.genre_id
JOIN invoice_line inl
ON inl.track_id = t.track_id
JOIN invoice iv
ON iv.invoice_id = inl.invoice_id
WHERE iv.billing_country != 'USA'
GROUP BY genre_id,iv.billing_country
),
ranking_genres as (
SELECT genre_id,genre_name,country,total_revenue,DENSE_RANK() OVER(PARTITION BY country ORDER BY total_revenue desc) as rnk
FROM genres_From_countries_not_USA
)

SELECT genre_name,country
FROM ranking_genres
WHERE rnk = 1
ORDER BY total_revenue desc;

-- SELECT COUNT(distinct billing_country) as total_countries
-- FROM invoice;

-- Q3. Customer Purchasing Behavior Analysis: How do the purchasing
--   habits (frequency, basket size, spending amount) of long-term
--   customers differ from those of new customers? What insights can these patter
With cte as (
SELECT c.customer_id,c.first_name,c.last_name,MIN(iv.invoice_date) as first_purchase,MAX(iv.invoice_date) as latest_purchase,
COUNT(iv.invoice_date) as total_purchases,
SUM(iv.total) as total_sales,
SUM(inl.quantity) as total_items
FROM customer c
LEFT JOIN invoice iv
ON c.customer_id = iv.customer_id
LEFT JOIN invoice_line inl
ON iv.invoice_id = inl.invoice_id
GROUP BY customer_id
),
cte2 as (
SELECT customer_id,CONCAT(first_name,' ',last_name) as customer_name,ABS(TIMESTAMPDIFF(MONTH, first_purchase,latest_purchase)) as customer_tenure,
total_purchases,total_sales,total_items 
FROM cte
),
cte3 as (
SELECT ROUND(AVG(customer_tenure),2) as avg_customer_tenure
FROM cte2
),
cte4 as (
SELECT *,CASE
			WHEN customer_tenure > (SELECT  avg_customer_tenure FROM cte3) THEN "Long_Term_Customer"
            ELSE "Short_Term_Customer"
            END as category_customers
FROM cte2
)
SELECT category_customers,COUNT(category_customers) as type_customers_count,SUM(total_purchases) as overall_purchases,
SUM(total_sales) as overall_sales,SUM(total_items) as overall_items
FROM cte4
GROUP BY category_customers;


-- Q4. Product Affinity Analysis: Which music genres, artists, or albums are frequently purchased together 
-- by customers? How can this information guide product recommendations and cross-selling initiatives?


WITH invoice_genres as (
    SELECT DISTINCT inl.invoice_id,g.genre_id
    FROM invoice_line inl
    JOIN track t on inl.track_id = t.track_id
    JOIN genre g on g.genre_id = t.genre_id
),
genre_pairs as (
    SELECT
        ig1.genre_id as genre1_id,
        ig2.genre_id as genre2_id,
        COUNT(DISTINCT ig1.invoice_id) as frequency
    FROM invoice_genres ig1
    JOIN invoice_genres ig2 ON ig1.invoice_id = ig2.invoice_id 
	AND ig1.genre_id < ig2.genre_id
    GROUP BY ig1.genre_id, ig2.genre_id
    HAVING COUNT(DISTINCT ig1.invoice_id) > 1 
)
SELECT
    g1.name as genre1,
    g2.name as genre2,
    gp.frequency
FROM genre_pairs gp
JOIN genre g1 ON gp.genre1_id = g1.genre_id
JOIN genre g2 ON gp.genre2_id = g2.genre_id
ORDER BY gp.frequency desc
LIMIT 10;  

WITH invoice_artists as (
    SELECT DISTINCT il.invoice_id,a.artist_id
    FROM invoice_line il
    JOIN track t ON il.track_id = t.track_id
    JOIN album al ON t.album_id = al.album_id
    JOIN artist a ON al.artist_id = a.artist_id
),
artist_pairs as (
    SELECT
        ia1.artist_id as artist1_id,
        ia2.artist_id as artist2_id,
        COUNT(DISTINCT ia1.invoice_id) as frequency
    FROM invoice_artists ia1
    JOIN invoice_artists ia2 ON ia1.invoice_id = ia2.invoice_id 
    AND ia1.artist_id < ia2.artist_id
    GROUP BY ia1.artist_id, ia2.artist_id
    HAVING COUNT(DISTINCT ia1.invoice_id) > 1 
)
SELECT
    a1.name as artist1,
    a2.name as artist2,
    ap.frequency
FROM artist_pairs ap
JOIN artist a1 ON ap.artist1_id = a1.artist_id
JOIN artist a2 ON ap.artist2_id = a2.artist_id
ORDER BY ap.frequency desc
LIMIT 10;  

WITH invoice_albums as (
    SELECT DISTINCT il.invoice_id,al.album_id
    FROM invoice_line il
    JOIN track t ON il.track_id = t.track_id
    JOIN album al ON t.album_id = al.album_id
),
album_pairs as (
    SELECT ia1.album_id as album1_id,ia2.album_id as album2_id,COUNT(DISTINCT ia1.invoice_id) as frequency
    FROM invoice_albums ia1
    JOIN invoice_albums ia2 ON ia1.invoice_id = ia2.invoice_id 
	AND ia1.album_id < ia2.album_id
    GROUP BY ia1.album_id, ia2.album_id
    HAVING COUNT(DISTINCT ia1.invoice_id) > 1 
)
SELECT al1.title as album1,al2.title as album2,ap.frequency
FROM album_pairs ap
JOIN album al1 ON ap.album1_id = al1.album_id
JOIN album al2 ON ap.album2_id = al2.album_id
ORDER BY ap.frequency desc
LIMIT 10; 

-- Q5. Regional Market Analysis: Do customer purchasing behaviors and churn rates vary across different geographic 
-- regions or store locations? How might these correlate with local demographic or economic factors

With mycte as (
SELECT billing_country,billing_city,billing_state,invoice_id,total,customer_id,EXTRACT(YEAR FROM invoice_date) as year
FROM invoice
),
country_level_churn_analysis_over_cohort_years as (
SELECT ct1.billing_country as country,ct1.year as start_year,COUNT(DISTINCT ct1.invoice_id) as num_invoices,SUM(ct1.total) as total_sales,
ROUND((COUNT(DISTINCT ct1.customer_id) - COUNT(DISTINCT ct2.customer_id)) * 100.0 / COUNT(DISTINCT ct1.customer_id), 2) as churn_rate
FROM mycte ct1
LEFT JOIN mycte ct2 ON ct1.customer_id = ct2.customer_id AND ct1.billing_country = ct2.billing_country
      AND ct2.year = ct1.year + 1
GROUP BY ct1.billing_country, ct1.year
ORDER BY ct1.billing_country, ct1.year
 ),
city_level_churn_analysis_over_chort_years as (
SELECT ct1.billing_city as city,ct1.year as start_year,
COUNT(DISTINCT ct1.invoice_id) as num_invoices,
SUM(ct1.total) as total_sales,
ROUND((COUNT(DISTINCT ct1.customer_id) - COUNT(DISTINCT ct2.customer_id)) * 100.0 / COUNT(DISTINCT ct1.customer_id), 2) as churn_rate
FROM mycte ct1
LEFT JOIN mycte ct2 ON ct1.customer_id = ct2.customer_id AND ct1.billing_city = ct2.billing_city
      AND ct2.year = ct1.year + 1
GROUP BY ct1.billing_city, ct1.year
ORDER BY ct1.billing_city, ct1.year
),
state_level_churn_analysis_over_cohort_of_years as (
SELECT ct1.billing_state,ct1.year as start_year,
ROUND((COUNT(DISTINCT ct1.customer_id) - COUNT(DISTINCT ct2.customer_id)) * 100.0 / COUNT(DISTINCT ct1.customer_id), 2) as churn_rate
FROM mycte ct1
LEFT JOIN mycte ct2 ON ct1.customer_id = ct2.customer_id AND ct1.billing_state = ct2.billing_state
      AND ct2.year = ct1.year + 1
GROUP BY ct1.billing_state, ct1.year
ORDER BY ct1.billing_state, ct1.year
)
SELECT country,COUNT(start_year) as no_of_years_present,
ROUND(AVG(churn_rate),2) as avg_churn_rate,SUM(num_invoices) as total_purchases,ROUND(AVG(total_sales),2) as avg_sales
FROM country_level_churn_analysis_over_cohort_years
GROUP BY country;

-- Q6. Customer Risk Profiling: Based on customer profiles (age, gender, location, purchase history),
--  which customer segments are more likely to
-- churn or pose a higher risk of reduced spending? What factors contribute to this risk?

SELECT c.customer_id,CONCAT(c.first_name," ",c.last_name) as customer_name,iv.billing_country as country
,EXTRACT(YEAR FROM iv.invoice_date) as cohort_year,COUNT(invoice_id) as no_of_orders,SUM(total) as total_spendings
FROM invoice iv
LEFT JOIN customer c
ON c.customer_id = iv.customer_id
GROUP BY c.customer_id,c.first_name,c.last_name,iv.billing_country,EXTRACT(YEAR FROM iv.invoice_date);

-- Q7. Customer Lifetime Value Modeling: How can you leverage customer data (tenure, purchase history, engagement)
-- to predict the lifetime value of different customer segments? This could inform targeted marketing 
-- and loyalty program strategies. Can you observe any
-- common characteristics or purchase patterns among customers who have stopped purchasing?

WITH customer_activity AS (
    SELECT 
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        COUNT(i.invoice_id) AS total_purchases,
        SUM(i.total) AS total_spent,
        DATEDIFF(MAX(i.invoice_date), MIN(i.invoice_date)) AS tenure_days,
        ROUND(SUM(i.total) / NULLIF(COUNT(i.invoice_id), 0), 2) AS avg_spend_per_purchase
    FROM customer c
    JOIN invoice i 
        ON c.customer_id = i.customer_id
    GROUP BY c.customer_id, c.first_name, c.last_name
)
SELECT 
    customer_name,
    CASE
        WHEN tenure_days >= 1200 AND total_purchases >= 12 AND total_spent > 100 THEN 'High CLV'
        WHEN tenure_days BETWEEN 1000 AND 1199 AND total_purchases BETWEEN 9 AND 11 AND total_spent BETWEEN 70 AND 100 THEN 'Medium CLV'
        ELSE 'Low CLV'
    END AS clv_segment
FROM customer_activity
ORDER BY total_spent DESC;



-- Q11. Chinook is interested in understanding the purchasing behavior of customers based on 
-- their geographical location. They want to know the average total amount spent by customers 
-- from each country, along with the number of customers and the average 
-- number of tracks purchased per customer. Write an SQL query to provide this information.
With mycte as (
SELECT billing_country,customer_id,SUM(total) as total_amount_spent,
COUNT(distinct t.track_id) as no_of_tracks_purchased
FROM invoice iv
JOIN invoice_line inl
ON iv.invoice_id = inl.invoice_id
JOIN track t
ON inl.track_id = t.track_id
GROUP BY billing_country,customer_id
)

SELECT billing_country,COUNT(distinct customer_id) as no_of_customers,
ROUND(AVG(total_amount_spent),2) as avg_amount_spent,ROUND(AVG(no_of_tracks_purchased),2)
 as avg_tracks_purchased
FROM mycte
GROUP BY billing_country
ORDER BY avg_amount_spent desc,billing_country