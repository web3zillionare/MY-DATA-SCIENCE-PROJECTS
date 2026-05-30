/* =============================================================
   APPLE ITUNES MUSIC STORE ANALYSIS
   Author: Vansh Kochar
   Description:
   This SQL script performs exploratory and advanced analysis
   on the Apple iTunes database to extract insights about
   customer behavior, music popularity, revenue trends,
   employee performance, and geographic sales distribution.
   ============================================================= */



/* =============================================================
   SECTION 1 — EMPLOYEE & ORGANIZATION ANALYSIS
   ============================================================= */


/* -------------------------------------------------------------
   Q1: Who is the senior most employee based on hierarchy?
   Insight:
   The employee who does not report to anyone is the highest
   authority in the organization.
--------------------------------------------------------------*/

SELECT 
    first_name,
    last_name,
    title
FROM employee
WHERE reports_to IS NULL;



/* =============================================================
   SECTION 2 — SALES & REVENUE ANALYSIS
   ============================================================= */


/* -------------------------------------------------------------
   Q2: Which countries have the highest number of invoices?
   Insight:
   Identifies countries generating the highest transaction volume.
--------------------------------------------------------------*/

SELECT 
    billing_country,
    COUNT(*) AS total_invoices
FROM invoice
GROUP BY billing_country
ORDER BY total_invoices DESC;



/* -------------------------------------------------------------
   Q3: What are the top 3 highest invoice totals?
   Insight:
   Helps identify the highest value purchases in the store.
--------------------------------------------------------------*/

SELECT 
    invoice_id,
    total
FROM invoice
ORDER BY total DESC
LIMIT 3;



/* -------------------------------------------------------------
   Q4: Which city generates the highest revenue?
   Insight:
   The city with the highest revenue is the best candidate
   for hosting marketing events or promotions.
--------------------------------------------------------------*/

SELECT 
    billing_city,
    SUM(total) AS total_revenue
FROM invoice
GROUP BY billing_city
ORDER BY total_revenue DESC
LIMIT 1;



/* -------------------------------------------------------------
   Q5: Who is the best customer?
   Insight:
   The best customer is defined as the customer who has
   spent the most money on music purchases.
--------------------------------------------------------------*/

SELECT 
    c.customer_id,
    c.first_name,
    c.last_name,
    SUM(i.total) AS total_spent
FROM customer c
JOIN invoice i
ON c.customer_id = i.customer_id
GROUP BY c.customer_id
ORDER BY total_spent DESC
LIMIT 1;



/* -------------------------------------------------------------
   Q6: Average Customer Lifetime Value
   Insight:
   Determines the average amount spent by customers across
   their lifetime purchases.
--------------------------------------------------------------*/

SELECT 
    AVG(total_spent) AS avg_customer_value
FROM (
    SELECT 
        customer_id,
        SUM(total) AS total_spent
    FROM invoice
    GROUP BY customer_id
) t;



/* -------------------------------------------------------------
   Q7: Monthly revenue trends
   Insight:
   Shows how sales evolve over time and helps identify
   seasonal trends in music purchases.
--------------------------------------------------------------*/

SELECT 
    DATE_TRUNC('month', invoice_date) AS month,
    SUM(total) AS revenue
FROM invoice
GROUP BY month
ORDER BY month;



/* =============================================================
   SECTION 3 — PRODUCT & CONTENT ANALYSIS
   ============================================================= */


/* -------------------------------------------------------------
   Q8: Tracks longer than the average song length
   Insight:
   Identifies unusually long songs compared to the catalog average.
--------------------------------------------------------------*/

SELECT 
    name,
    milliseconds
FROM track
WHERE milliseconds > (
    SELECT AVG(milliseconds)
    FROM track
)
ORDER BY milliseconds DESC;



/* -------------------------------------------------------------
   Q9: Tracks that have never been purchased
   Insight:
   Highlights underutilized content that could be promoted.
--------------------------------------------------------------*/

SELECT 
    t.name
FROM track t
LEFT JOIN invoice_line il
ON t.track_id = il.track_id
WHERE il.track_id IS NULL;



/* -------------------------------------------------------------
   Q10: Average price per music genre
   Insight:
   Shows how pricing differs between genres.
--------------------------------------------------------------*/

SELECT 
    g.name AS genre,
    AVG(t.unit_price) AS avg_price
FROM track t
JOIN genre g
ON t.genre_id = g.genre_id
GROUP BY g.name
ORDER BY avg_price DESC;



/* =============================================================
   SECTION 4 — ARTIST & GENRE PERFORMANCE
   ============================================================= */


/* -------------------------------------------------------------
   Q11: Top 5 highest grossing artists
   Insight:
   Identifies artists generating the most revenue.
--------------------------------------------------------------*/

SELECT 
    ar.name AS artist,
    SUM(il.unit_price * il.quantity) AS revenue
FROM invoice_line il
JOIN track t ON il.track_id = t.track_id
JOIN album al ON t.album_id = al.album_id
JOIN artist ar ON al.artist_id = ar.artist_id
GROUP BY ar.name
ORDER BY revenue DESC
LIMIT 5;



/* -------------------------------------------------------------
   Q12: Most popular song based on purchase frequency
   Insight:
   Identifies the most frequently purchased track.
--------------------------------------------------------------*/

SELECT 
    t.name AS track,
    COUNT(il.quantity) AS purchases
FROM invoice_line il
JOIN track t
ON il.track_id = t.track_id
GROUP BY t.name
ORDER BY purchases DESC
LIMIT 1;



/* -------------------------------------------------------------
   Q13: Genre popularity by number of purchases
   Insight:
   Helps understand customer music preferences.
--------------------------------------------------------------*/

SELECT 
    g.name AS genre,
    COUNT(il.quantity) AS purchases
FROM invoice_line il
JOIN track t ON il.track_id = t.track_id
JOIN genre g ON t.genre_id = g.genre_id
GROUP BY g.name
ORDER BY purchases DESC;



/* =============================================================
   SECTION 5 — EMPLOYEE PERFORMANCE
   ============================================================= */


/* -------------------------------------------------------------
   Q14: Revenue generated by each employee
   Insight:
   Evaluates sales performance of support representatives.
--------------------------------------------------------------*/

SELECT 
    e.first_name,
    e.last_name,
    SUM(i.total) AS revenue_generated
FROM employee e
JOIN customer c
ON e.employee_id = c.support_rep_id
JOIN invoice i
ON c.customer_id = i.customer_id
GROUP BY e.first_name, e.last_name
ORDER BY revenue_generated DESC;



/* =============================================================
   SECTION 6 — GEOGRAPHIC SALES ANALYSIS
   ============================================================= */


/* -------------------------------------------------------------
   Q15: Revenue generated by each country
   Insight:
   Identifies the most profitable markets globally.
--------------------------------------------------------------*/

SELECT 
    c.country,
    SUM(i.total) AS revenue
FROM customer c
JOIN invoice i
ON c.customer_id = i.customer_id
GROUP BY c.country
ORDER BY revenue DESC;



/* -------------------------------------------------------------
   Q16: Most popular genre for each country
   Insight:
   Reveals regional music preferences.
--------------------------------------------------------------*/

SELECT *
FROM (
    SELECT 
        c.country,
        g.name AS genre,
        COUNT(il.quantity) AS purchases,
        RANK() OVER (
            PARTITION BY c.country
            ORDER BY COUNT(il.quantity) DESC
        ) AS rank
    FROM customer c
    JOIN invoice i ON c.customer_id = i.customer_id
    JOIN invoice_line il ON i.invoice_id = il.invoice_id
    JOIN track t ON il.track_id = t.track_id
    JOIN genre g ON t.genre_id = g.genre_id
    GROUP BY c.country, g.name
) ranked
WHERE rank = 1;



/* =============================================================
   SECTION 7 — CUSTOMER RETENTION ANALYSIS
   ============================================================= */


/* -------------------------------------------------------------
   Q17: Purchase frequency per customer
   Insight:
   Identifies loyal customers and high purchase frequency users.
--------------------------------------------------------------*/

SELECT 
    customer_id,
    COUNT(invoice_id) AS total_orders
FROM invoice
GROUP BY customer_id
ORDER BY total_orders DESC;



/* -------------------------------------------------------------
   Q18: Customer ranking based on spending
   Insight:
   Uses window functions to rank customers by revenue contribution.
--------------------------------------------------------------*/

SELECT 
    customer_id,
    SUM(total) AS spending,
    RANK() OVER (ORDER BY SUM(total) DESC) AS rank
FROM invoice
GROUP BY customer_id;



/* =============================================================
   SECTION 8 — MEDIA TYPE ANALYSIS
   ============================================================= */


/* -------------------------------------------------------------
   Q19: Most popular media types
   Insight:
   Shows which audio formats are purchased most frequently.
--------------------------------------------------------------*/

SELECT 
    mt.name AS media_type,
    COUNT(il.quantity) AS purchases
FROM invoice_line il
JOIN track t
ON il.track_id = t.track_id
JOIN media_type mt
ON t.media_type_id = mt.media_type_id
GROUP BY mt.name
ORDER BY purchases DESC;