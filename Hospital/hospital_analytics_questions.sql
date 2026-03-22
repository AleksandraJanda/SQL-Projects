-- Connect to database (MySQL only)
USE hospital_db;

SELECT * FROM encounters LIMIT 10;
SELECT * FROM patients LIMIT 10;
SELECT * FROM payers LIMIT 10;
SELECT * FROM procedures LIMIT 10;

-- OBJECTIVE 1: ENCOUNTERS OVERVIEW

-- a. How many total encounters occurred each year?
SELECT	YEAR(start), COUNT(*)
FROM	encounters
GROUP BY YEAR(start)
ORDER BY YEAR(start);

SELECT	DISTINCT YEAR(start), COUNT(*) OVER (PARTITION BY YEAR(start))
FROM	encounters
ORDER BY YEAR(start);

-- b. For each year, what percentage of all encounters belonged to each encounter class
-- (ambulatory, outpatient, wellness, urgent care, emergency, and inpatient)?
WITH year_encounters AS (
	SELECT	YEAR(start) AS year, COUNT(*) as year_count
	FROM	encounters
	GROUP BY YEAR(start)
)
SELECT	YEAR(e.start) AS year, e.encounterclass AS class, ROUND((COUNT(e.id) / y.year_count) * 100, 2) AS percent
FROM	encounters e
		JOIN year_encounters y ON y.year = YEAR(e.start)
GROUP BY YEAR(e.start), e.encounterclass, y.year_count
ORDER BY YEAR(e.start), e.encounterclass;

-- c. What percentage of encounters were over 24 hours versus under 24 hours?

SELECT	(SELECT COUNT(*) from encounters) as all_encounters, 
        COUNT(*) as over_24, 
        ROUND((COUNT(*)  / (SELECT COUNT(*) from encounters)) * 100, 2) AS over_24_percent
FROM 	encounters
WHERE 	TIMEDIFF(stop,start) > '24:00:00';

-- OBJECTIVE 2: COST & COVERAGE INSIGHTS

-- a. How many encounters had zero payer coverage, and what percentage of total encounters does this represent?
WITH all_encounters AS (
	SELECT COUNT(*) AS all_e FROM encounters
),
no_payer_coverage AS (
	SELECT COUNT(*) AS no_payer_coverage_count FROM encounters WHERE payer_coverage = 0
)
SELECT 	no_payer_coverage_count, ROUND((no_payer_coverage_count / all_e) * 100, 2) AS no_payer_coverage_percent
FROM	all_encounters, no_payer_coverage;

SELECT	(SELECT COUNT(*) FROM encounters WHERE payer_coverage = 0) AS no_payer_coverage_count,
		ROUND(((SELECT COUNT(*) FROM encounters WHERE payer_coverage = 0) / COUNT(*)) * 100, 2) AS no_payer_coverage_percent
FROM	encounters;

-- b. What are the top 10 most frequent procedures performed and the average base cost for each?
SELECT	code, description, AVG(base_cost) AS average_cost, COUNT(*) AS frequency
FROM	procedures
GROUP BY code, description
ORDER BY COUNT(*) DESC
LIMIT 10;

-- c. What are the top 10 procedures with the highest average base cost and the number of times they were performed?
SELECT	code, description, AVG(base_cost) AS average_cost, COUNT(*) AS frequency
FROM	procedures
GROUP BY code, description
ORDER BY AVG(base_cost) DESC
LIMIT 10;

-- d. What is the average total claim cost for encounters, broken down by payer?
SELECT 	p.name, ROUND(AVG(e.total_claim_cost),2) AS average_claim_cost
FROM	encounters e
		JOIN payers p ON p.id = e.payer
GROUP BY p.name
ORDER BY p.name;

-- OBJECTIVE 3: PATIENT BEHAVIOR ANALYSIS

-- a. How many unique patients were admitted each quarter over time?
SELECT 	YEAR(e.start) AS year, QUARTER(e.start) as q, COUNT(DISTINCT patient) as unique_patients
FROM	encounters e
GROUP BY YEAR(e.start), QUARTER(e.start)
ORDER BY YEAR(e.start), QUARTER(e.start);

-- b. How many patients were readmitted within 30 days of a previous encounter?
WITH next_dates AS (
	SELECT 	patient,
			start AS prev_date,
			LEAD(start) OVER (PARTITION BY patient ORDER BY start) AS next_date
	FROM 	encounters
)
SELECT	SUM(DATEDIFF(next_date, prev_date) <= 30) AS readmissions_30
FROM	next_dates;

WITH next_dates AS (
	SELECT 	patient,
			start AS prev_date,
			LEAD(start) OVER (PARTITION BY patient ORDER BY start) AS next_date
	FROM 	encounters
)
SELECT	COUNT(*) AS readmissions_30
FROM	next_dates
WHERE 	DATEDIFF(next_date, prev_date) <= 30;

WITH next_dates AS (
	SELECT 	patient,
			start AS prev_date,
			LEAD(start) OVER (PARTITION BY patient ORDER BY start) AS next_date
	FROM 	encounters
)
SELECT	COUNT(DISTINCT patient) AS patients_readmitted_30 # unique patients
FROM	next_dates
WHERE 	DATEDIFF(next_date, prev_date) <= 30;

-- c. Which patients had the most readmissions?
SELECT	CONCAT(REGEXP_REPLACE(p.first, '[0-9]+', ''), ' ', REGEXP_REPLACE(p.last, '[0-9]+', '')) AS patient,
		COUNT(e.id) - 1 AS readmissions
FROM 	encounters e
		JOIN patients p ON e.patient = p.id
GROUP BY p.first, p.last
HAVING	readmissions > 0
ORDER BY COUNT(e.id) DESC;
