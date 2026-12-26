-- Disclaimer: The questions were AI generated, I did the queries myself, while AI gave feedback and hints.
-- PROJECT: Car registrations in Malaysia, Jan 2022 to Nov 2026
-- Data: data.gov.my, 4,092,141 registrations. Tool: PostgreSQL.
--
-- Key findings
-- 1. Registrations rose from 744,762 (2022) to 870,327 (2025). 
--    Jan-Nov 2026 was 1.9% above the same months of 2025.
-- 2. Malaysian brands held 58.9% and Japanese brands 31.1% (all years).
-- 3. Electric share rose from 0.42% (2022) to 7.85% (Jan-Nov 2026).
-- 4. December was the busiest month in each year, 2022-2025.
-- 5. In 2025, Chery gained the most registrations (+11,979), while Honda lost the most (-9,674).
--
-- Data limit: 85.8% of rows show "Rakan Niaga" instead of a state, so state results (Q5, Q7) do not represent the whole market.


-- ---------------------------------------------------------------------
-- Q1: How many cars were registered each year?
-- ---------------------------------------------------------------------
-- Finding: 1) Full years: registrations rose from 744,762(2022) to 870,327(2025).
--          2) Jan to Nov: They rose every year, 2026 growth rate was 1.9%, highest growth rate was 12.4%              (2022-2023), lowest growth rate was 0.2%(2024-2025), growth_rate was positive from 2023 to                  2026, with highest at 12.4%.  
--         
--Jan to Nov--
WITH t AS(
SELECT EXTRACT(year FROM date_reg) as year,
       
       COUNT(*) AS cars_registered
	   
 FROM cars.registrations
 WHERE EXTRACT(month FROM date_reg) BETWEEN '1'AND '11'
 GROUP by EXTRACT(year FROM date_reg)
 ),
 t1 AS(
      SELECT year,
	         cars_registered,
			 LAG(cars_registered,1)OVER(ORDER BY year)AS prev_year_registrations
       FROM t)

SELECT year,
       cars_registered,
	   ROUND((cars_registered-prev_year_registrations)::numeric/ prev_year_registrations*100,1) AS YoY_growth_rate
	   
FROM t1
ORDER BY year;

--Full Year--
SELECT EXTRACT(year FROM date_reg) as year,
       COUNT(*)AS cars_registered
 FROM cars.registrations
 GROUP BY year 
 ORDER BY year;

-- ---------------------------------------------------------------------
-- Q2: Which 10 makers had the most registrations in 2025, and what
--     share of the year's total does each have?
-- ---------------------------------------------------------------------
-- Finding: 
-- Maker Perodua and Proton have market share of 58.8% in 2025.
-- Perodua led with 359,904 car registrations followed by Proton at 151,561 car registrations in 2025.
-- Toyota(14.83%), Honda(8.69%).
-- Chery(3.64%) and BYD(1.66%) ranked 5th and 6th, ahead of Mitsubishi(1.59%) and Mazda(1.10%)
-- The top 10 makers make up 92.2% of 2025 registrations


-- top 10 makers that have the most registrations--
SELECT maker,
       COUNT(*) AS car_registered
  FROM cars.registrations
  WHERE EXTRACT(year FROM date_reg)= '2025'
  GROUP BY maker
  ORDER BY car_registered DESC
  LIMIT 10;



-- market_share for each maker--
WITH t AS(
SELECT maker,
       COUNT(*)AS car_registered
	   
 FROM cars.registrations
 WHERE EXTRACT(year FROM date_reg)= '2025'
 GROUP BY maker
 
 ),
 t1 AS(
       SELECT maker,
	          car_registered,
	          SUM(car_registered)OVER()AS total_registered
			  
         FROM t
		 )
		 
 SELECT maker,
        ROUND((car_registered)::numeric/ total_registered* 100,2) AS market_share
 FROM t1
 ORDER BY market_share DESC
 LIMIT 10;



-- ---------------------------------------------------------------------
-- Q3: How fast is the electric share growing year by year?
-- ---------------------------------------------------------------------
-- Finding:
-- In 2022, electric market share was 0.42%, and it's increased to 7.85% in 2026.
-- The fastest growth rate was in 2025-2026 with 2.70%.
-- Data only included 'electic'fuel type excluding hybrids.
-- Data in 2026 is only up until November 2026.
--
SELECT DISTINCT fuel
  FROM cars.registrations;
--year, market_share, yoy_growth_rate
WITH t AS(
       SELECT EXTRACT(year FROM date_reg) AS year,
       COUNT(*) AS car_registered,
	   COUNT(CASE WHEN fuel= 'electric'THEN 1 END)AS electric_reg
       FROM cars.registrations
       
	   GROUP BY EXTRACT(year FROM date_reg)),
     t1 AS(
	   SELECT year,
	          car_registered,
			  electric_reg,
	          ROUND((electric_reg::numeric)/
			  car_registered*100,2) AS electric_share
			  
		FROM t)	

SELECT year,
       car_registered,
	   electric_reg,
	   electric_share,
	   electric_share- LAG(electric_share)OVER(ORDER BY year) as change_pct_pts
	   
FROM t1
ORDER BY year;
			  
			  
-- ---------------------------------------------------------------------
-- Q4: Which months are busiest? Is there a seasonal pattern?
-- ---------------------------------------------------------------------
-- Finding: 
-- December was consistently the busiest month in car registrations across 4 years with 76,215 to 96,970 registrations, August often came in third busiest 3 out of 4 years.
--

--cars registered each month across year 2022-2025
SELECT EXTRACT(month FROM date_reg)AS month,
       
       COUNT(*) AS car_registered
  FROM cars.registrations
  WHERE date_reg BETWEEN '2022-01-01' AND '2025-12-31'
  GROUP BY EXTRACT(month FROM date_reg)
  ORDER BY month;

--find the busiest month--12 busiest acrross 2022-2025
WITH t AS(
SELECT EXTRACT(month FROM date_reg)AS month,
       EXTRACT(year FROM date_reg)AS year,
       DENSE_RANK()OVER(PARTITION BY EXTRACT(year FROM date_reg)ORDER BY COUNT(*)DESC )AS rnk,
       COUNT(*) AS car_registered
  FROM cars.registrations
  WHERE date_reg BETWEEN '2022-01-01' AND '2025-12-31'
    
  GROUP BY EXTRACT(year FROM date_reg),EXTRACT(month FROM date_reg))

SELECT *
  FROM t
  WHERE rnk<=3
  ORDER BY year;
  

-- include years to compare
SELECT EXTRACT(month FROM date_reg)AS month,
       EXTRACT(year FROM date_reg)AS year,
       COUNT(*) AS car_registered
  FROM cars.registrations
  WHERE date_reg BETWEEN '2022-01-01' AND '2025-12-31'
  GROUP BY EXTRACT(month FROM date_reg),EXTRACT(year FROm date_reg)
  ORDER BY year, car_registered DESC;
  
		
-- ---------------------------------------------------------------------
-- Q5: How does the fuel mix differ by state?
-- ---------------------------------------------------------------------
-- Finding:
-- Covers only the 14% of 2025 registrations with a recorded state
-- (excludes Rakan Niaga), so it may not represent each whole state.
-- 12 out of 14 states have the highest petrol share.
-- The top 3 states with highest electric share in 2025 are Pulau Pinang(11.74%), Melaka(11.66%), and  Selangor(10.88%), while Sabah(3.47%), Sarawak(2.76%), Terengganu(3.44%) have the lowest electric share.
-- Sabah(71.49%) and Sarawak(63.72%) stand out in diesel share.
--  


-- state, fuel, car_reg, share within state
-- count each state total car_regs
WITH t AS(
SELECT state,
       
       COUNT(CASE WHEN fuel= 'electric' THEN 1 END )AS electric_reg,
	   COUNT(CASE WHEN fuel= 'petrol'THEN 1 END)AS petrol_reg,
	   COUNT(CASE WHEN fuel IN ('diesel','greendiesel')THEN 1 END)AS diesel_reg,
	   COUNT(CASE WHEN fuel IN ('hybrid_diesel', 'hybrid_petrol')THEN 1 END )AS hybrid_reg,
	   COUNT(*) AS total_car_regs
  FROM cars.registrations
  WHERE EXTRACT(year FROM date_reg)= '2025'
    AND state <> 'Rakan Niaga'
 GROUP BY state)

SELECT state,
       total_car_regs,
	   ROUND((electric_reg)::numeric/ total_car_regs*100, 2) AS electric_share,
	   ROUND((petrol_reg)::numeric/ total_car_regs*100, 2) AS petrol_share,
	   ROUND((diesel_reg)::numeric/ total_car_regs*100, 2) AS diesel_share,
	   ROUND((hybrid_reg)::numeric/ total_car_regs*100, 2) AS hybrid_share
	   
  FROM t
  ORDER BY electric_share DESC
  ;
  
 
	   




-- ---------------------------------------------------------------------
-- Q6: Which makers gained or lost the most registrations from
--     2024 to 2025?
-- ---------------------------------------------------------------------
-- Finding:
-- Chery led with 11,979(60.85%) increase in registrations in 2025 compared to 2024, followed by BYD 5,837(68.11%) increases, and Proton with 3,974(2.69%) increases. 
-- Honda 2025 registrations decreased by 9,674(-11.34%), followed by Mazda -5,201(-35.17%) , Mercedes Benz -2,900(-24.42%).
-- Jetour grew from 3 to 2,743 cars (+2,740). Its 91,333% rise reflects the tiny 2024 base.

-- maker, count(*)2024, count(*)2025, 2025-2024
WITH t AS(
       SELECT maker, 
       COUNT(*)FILTER(WHERE EXTRACT(year from date_reg)= '2024')AS regs_2024,
	   COUNT(*)FILTER(WHERE EXTRACT(year from date_reg)= '2025')AS regs_2025
	   

 FROM cars.registrations
 WHERE EXTRACT(year FROM date_reg) IN ('2024','2025')
 GROUP BY maker)

SELECT maker,
       regs_2024,
	   regs_2025,
	   regs_2025- regs_2024 AS change,
	   ROUND((regs_2025-regs_2024)::numeric/ NULLIF(regs_2024,0)* 100,2) AS pct_change

FROM t
ORDER BY change DESC;


-- ---------------------------------------------------------------------
-- Q7: What are the top 3 models in each state?
-- ---------------------------------------------------------------------
-- Finding:
-- Toyota Hilux was the top model in 13 of 14 states, except in W.P.Kuala Lumpur.
-- Toyota Alphard was the 2nd top model in 9 of 14 states
-- Toyota Harrier ranked 3rd in 4 of 14 states
-- 
-- 5 of 42 of the top-3 places went to Perodua or Proton.
-- Based on 2025 registrations with a recorded state.
-- These are not representative of all sales: Perodua and Proton were 14.5% of recorded-state cars vs 58.8% of all 2025 registrations.

-----------------------------------------------------------------------------------
--state, maker,model, count, rnk
WITH t AS (
     SELECT state,
	        maker,
			model,
			COUNT(*) AS car_registered,
			DENSE_RANK()OVER(PARTITION BY state ORDER BY COUNT(*)DESC)AS rnk
	  FROM cars.registrations
	  WHERE EXTRACT(year FROM date_reg)= '2025'
	  GROUP BY state,maker,model)
SELECT*
FROM t
WHERE rnk<=3 AND state <> 'Rakan Niaga'
 ORDER BY state,rnk;


-- ---------------------------------------------------------------------
-- Q8: Which makers first appeared in the last two years, and how fast
--     are they growing?
-- ---------------------------------------------------------------------
-- Finding:
-- These figures are for makers who are new since December 2024, with at least 100 registrations
-- TQ Wuling has the highest number of registrations(870)in the last 12 months, followed by Jaecoo(246) registrations. These 2 makers are new to the market, only started in the latest 12 months. 
-- Denza registrations fell from 1,002 to 754, Maxus fell from 260 registrations to 38.
-- As the years included were from 2024 Dec to 2026 Nov, makers with registrations fewer than 100 are excluded, and the figures might not represent registrations under the same time period.
-----------------------------------------------------------------------------
-- maker, first date, previous 12 months, latest 12 months, change, % change

WITH t AS(
      SELECT
	  maker,
	  MIN(date_reg)AS first_date,
	  COUNT(*)FILTER(WHERE date_reg BETWEEN '2024-12-01'AND '2025-11-30')AS prev_12m,
	  COUNT(*)FILTER(WHERE date_reg BETWEEN '2025-12-01'AND '2026-11-30')AS last_12m
	  FROM cars.registrations
	  GROUP BY maker
	  HAVING MIN(date_reg)>= '2024-12-01'
	     AND COUNT(*)>100)

SELECT maker,
       first_date,
	   prev_12m,
	   last_12m,
	   last_12m-prev_12m AS change,
	   ROUND((last_12m-prev_12m)::numeric/ NULLIF(prev_12m,0)*100,1) as pct_change
from t
ORDER BY change DESC;
	  



-- ---------------------------------------------------------------------
-- Q9: Data quality: odd states, blank values, odd dates.
-- ---------------------------------------------------------------------
-- Finding: No blank values. Dates run from 2022-01-01 to 2026-11-30.
-- "Rakan Niaga" is not a state and covers 85.8% of rows.
---------------------------------------------------------------------------------
-- check for nulls-- 0 count for all
SELECT COUNT(*)FILTER (WHERE maker IS NULL OR TRIM(maker)='') as blank_makers,
       COUNT(*)FILTER (WHERE model IS NULL OR TRIM(model)= '')AS blank_models,
	   COUNT(*)FILTER (WHERE fuel IS NULL or TRIM(fuel)='')AS blank_fuel,
	   COUNT(*)FILTER (WHERE state IS NULL OR TRIM(state)='')AS blank_states,
	   COUNT(*)FILTER (WHERE type IS NULL or TRIM(type)='')AS blank_type,
	   COUNT(*)FILTER (WHERE date_reg IS NULL)AS blank_date
FROM cars.registrations;

-- check for date validity -- 2022-01-01 to 2026-11-30 -- 
SELECT MIN(date_reg)AS first_date,
       MAX(date_reg)AS last_date
  FROM cars.registrations;	   

-- "Rakan Niaga" appears in state but is not a state. It is 3,510,972 of 4,092,141 rows (85.8%). Kept in national totals, excluded from state questions.
SELECT COUNT(*) AS ttl_car_registered,
       COUNT(CASE WHEN state= 'Rakan Niaga'THEN 1 END)AS rakan_ttl,
	   ROUND(COUNT(CASE WHEN state= 'Rakan Niaga'THEN 1 END)::numeric/ COUNT(*)*100,1) as rakan_pct
 FROM cars.registrations;	   




-- ---------------------------------------------------------------------
-- Q10: Which country's brands dominate (Japan, Korea, China, Malaysia,
--      Europe)? Build your own maker-to-country lookup table first.
-- ---------------------------------------------------------------------
-- Finding:
-- Malaysian brands led with 58.9% of registrations (2,410,710), followed by Japanese brands at 31.1% (1,270,509). Together: 90.0%.
-- Europe (4.0%) and China (3.9%) were close behind.
-- Japan's share fell from 36.8% (2022) to 24.9% (Jan-Nov 2026), while China's rose from almost zero to 7.5%.
-- Covers 2022 to Nov 2026. Country = where the brand started.
-- "Other" = makers not in the lookup table (0.7%).

-- makers with number of registrations
SELECT maker, COUNT(*) AS car_registered
  FROM cars.registrations
 GROUP BY maker
 ORDER BY car_registered DESC
 LIMIT 30;

-- lookup table needed as country not listed
CREATE TABLE IF NOT EXISTS cars.maker_country(
             maker TEXT,
			 country TEXT);

-- fill the countries
TRUNCATE cars.maker_country;
INSERT INTO cars.maker_country (maker, country) VALUES
('Perodua', 'Malaysia'),
('Proton', 'Malaysia'),
('Toyota', 'Japan'),
('Honda', 'Japan'),
('Mitsubishi', 'Japan'),
('Chery', 'China'),
('Mazda', 'Japan'),
('Mercedes Benz', 'Europe'),
('BMW', 'Europe'),
('Nissan', 'Japan'),
('BYD', 'China'),
('Hyundai', 'Korea'),
('Isuzu', 'Japan'),
('Tesla', 'USA'),
('Ford', 'USA'),
('Lexus', 'Japan'),
('Jetour', 'China'),
('Mini', 'Europe'),
('Volkswagen', 'Europe'),
('Porsche', 'Europe'),
('Volvo', 'Europe'),
('Kia', 'Korea'),
('Zeekr', 'China'),
('Peugeot', 'Europe'),
('Land Rover', 'Europe'),
('Xpeng', 'China'),
('Suzuki', 'Japan'),
('Subaru', 'Japan'),
('MG', 'Europe'),
('Great Wall', 'China');

-- check the table
SELECT*
FROM cars.maker_country;
 
-- join tables to see countries with number of regs

SELECT COALESCE(c.country,'Other')AS country,
       COUNT(*)AS car_registered,
	   ROUND(COUNT(*)::numeric / SUM(COUNT(*)) OVER () * 100, 2) AS share
  FROM cars.registrations as r
  LEFT JOIN cars.maker_country as c
    ON c.maker= r.maker
GROUP BY COALESCE(c.country, 'Other')	
ORDER BY car_registered DESC;
	

-- ---------------------------------------------------------------------
-- Q11: Which car colours are most popular, and has the ranking
--      changed between Jan-Nov 2022 and Jan-Nov 2026?
-- Finding:
-- Grey overtook white as the most popular colour.
-- Jan-Nov 2022: white 25.0%, grey 20.3%, red 18.2%, silver 15.2%.
-- Jan-Nov 2026: grey 23.9%, white 20.3%, silver 14.9%, black 12.7%.
-- Black rose from 5th to 4th (7.7% to 12.7%), while red fell from
-- 3rd to 6th (18.2% to 10.8%).
-- Ranks compare the same months (Jan-Nov) in both years.

----------------------------------------------------------
--year, colour, car_regs, rnk
WITH t AS (
     SELECT EXTRACT(year FROM date_reg) AS year,
	        colour,
			COUNT(*)AS car_registered,
			DENSE_RANK()OVER(PARTITION BY EXTRACT(year FROM date_reg)ORDER BY COUNT(*)DESC)AS rnk
	  FROM cars.registrations
	 WHERE EXTRACT(year FROM date_reg) IN ('2022','2026')
	   AND EXTRACT(month FROM date_reg) BETWEEN '1'AND '11'
	GROUP by EXTRACT(year FROM date_reg), colour)

SELECT *
FROM t
ORDER BY year, rnk;

