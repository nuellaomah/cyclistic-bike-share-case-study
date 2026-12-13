-- =====================================================================
-- Cyclistic bike-share case study: SQL used for cleaning and analysis
-- Tool: DuckDB (command-line). Data: 12 monthly Divvy trip files,
-- October 2025 to September 2026.
-- Replace C:\path\to\Raw data\ with the folder that holds your CSV files.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 0. SETUP
-- ---------------------------------------------------------------------
-- Create (or reopen) the database file, then switch to it.
-- Run these two lines every time DuckDB is reopened.
ATTACH 'cyclistic.duckdb' AS cyc;
USE cyc;


-- ---------------------------------------------------------------------
-- 1. LOAD THE RAW DATA
-- ---------------------------------------------------------------------
-- Inspect the columns of one monthly file.
DESCRIBE SELECT * FROM read_csv('C:\path\to\Raw data\202601-divvy-tripdata.csv');

-- Count rows across all 12 files together.
SELECT COUNT(*) FROM read_csv('C:\path\to\Raw data\*.csv');

-- Save all 12 months into one table. trips_raw stays untouched from here on.
CREATE TABLE trips_raw AS
SELECT * FROM read_csv('C:\path\to\Raw data\*.csv');

SELECT COUNT(*) FROM trips_raw;   -- 6,171,785 rows


-- ---------------------------------------------------------------------
-- 2. CHECK THE DATA
-- ---------------------------------------------------------------------
-- 2a. Trips per month (a 13th month, 2025-09, appears with only 71 trips).
SELECT strftime(started_at, '%Y-%m') AS month, COUNT(*) AS trips
FROM trips_raw
GROUP BY month
ORDER BY month;

-- 2b. Duplicate ride_ids.
SELECT COUNT(*) - COUNT(DISTINCT ride_id) AS duplicate_rows FROM trips_raw;   -- 35

-- 2c. Look at some of the duplicates.
SELECT ride_id, rideable_type, started_at, ended_at, member_casual
FROM trips_raw
WHERE ride_id IN (
  SELECT ride_id FROM trips_raw GROUP BY ride_id HAVING COUNT(*) > 1
)
ORDER BY ride_id
LIMIT 10;

-- 2d. Are the duplicates exact copies of the whole row?
-- total_rows minus distinct_rows = 35, so yes.
SELECT
  (SELECT COUNT(*) FROM trips_raw) AS total_rows,
  (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM trips_raw)) AS distinct_rows;

-- 2e. Missing values in key columns.
SELECT
  COUNT(*) FILTER (WHERE ride_id IS NULL) AS ride_id,
  COUNT(*) FILTER (WHERE rideable_type IS NULL) AS rideable_type,
  COUNT(*) FILTER (WHERE started_at IS NULL) AS started_at,
  COUNT(*) FILTER (WHERE ended_at IS NULL) AS ended_at,
  COUNT(*) FILTER (WHERE start_station_name IS NULL) AS start_station_name,
  COUNT(*) FILTER (WHERE end_station_name IS NULL) AS end_station_name,
  COUNT(*) FILTER (WHERE end_lat IS NULL) AS end_lat,
  COUNT(*) FILTER (WHERE member_casual IS NULL) AS member_casual
FROM trips_raw;

-- 2f. Which bike types have no start station? (all blanks are electric bikes)
SELECT rideable_type,
  COUNT(*) AS trips,
  COUNT(*) FILTER (WHERE start_station_name IS NULL) AS no_start_station
FROM trips_raw
GROUP BY rideable_type;

-- 2g. Ride-length problems.
SELECT
  COUNT(*) FILTER (WHERE ended_at <= started_at) AS zero_or_negative,
  COUNT(*) FILTER (WHERE ended_at > started_at
                   AND ended_at - started_at < INTERVAL 1 MINUTE) AS under_1_min,
  COUNT(*) FILTER (WHERE ended_at - started_at > INTERVAL 24 HOUR) AS over_24_hours,
  MIN(ended_at - started_at) AS shortest,
  MAX(ended_at - started_at) AS longest
FROM trips_raw;


-- ---------------------------------------------------------------------
-- 3. CLEAN THE DATA
-- ---------------------------------------------------------------------
-- Rules: remove exact duplicates; keep trips that started between
-- 1 Oct 2025 and 30 Sep 2026; keep rides from 1 minute up to 24 hours.
-- Add ride length, day of week, month and start hour.
CREATE TABLE trips_clean AS
WITH dedup AS (SELECT DISTINCT * FROM trips_raw)
SELECT *,
  date_diff('second', started_at, ended_at) AS ride_length_sec,
  round(date_diff('second', started_at, ended_at) / 60.0, 2) AS ride_length_min,
  dayname(started_at) AS day_of_week,
  isodow(started_at) AS day_num,          -- 1 = Monday ... 7 = Sunday
  strftime(started_at, '%Y-%m') AS month,
  hour(started_at) AS start_hour
FROM dedup
WHERE started_at >= TIMESTAMP '2025-10-01'
  AND started_at <  TIMESTAMP '2026-10-01'
  AND ended_at - started_at >= INTERVAL 1 MINUTE
  AND ended_at - started_at <= INTERVAL 24 HOUR;


-- ---------------------------------------------------------------------
-- 4. VERIFY THE CLEANED TABLE
-- ---------------------------------------------------------------------
SELECT COUNT(*) FROM trips_clean;   -- 6,007,154 rows

SELECT
  MIN(started_at) AS first_trip,
  MAX(started_at) AS last_trip,
  MIN(ride_length_min) AS shortest_min,
  MAX(ride_length_min) AS longest_min
FROM trips_clean;

SELECT member_casual, COUNT(*) AS trips
FROM trips_clean
GROUP BY member_casual;

SELECT month, COUNT(*) AS trips
FROM trips_clean
GROUP BY month
ORDER BY month;


-- ---------------------------------------------------------------------
-- 5. ANALYSIS
-- ---------------------------------------------------------------------
-- 5a. Ride length by rider type (average and median).
SELECT member_casual,
  COUNT(*) AS trips,
  round(AVG(ride_length_min), 2) AS avg_min,
  round(median(ride_length_min), 2) AS median_min
FROM trips_clean
GROUP BY member_casual;

-- 5b. Day of the week.
SELECT member_casual, day_num, day_of_week,
  COUNT(*) AS trips,
  round(AVG(ride_length_min), 2) AS avg_min
FROM trips_clean
GROUP BY member_casual, day_num, day_of_week
ORDER BY member_casual, day_num;

-- 5c. Month of the year.
SELECT month, member_casual,
  COUNT(*) AS trips,
  round(AVG(ride_length_min), 2) AS avg_min
FROM trips_clean
GROUP BY month, member_casual
ORDER BY month, member_casual;

-- 5d. Bike type.
SELECT rideable_type, member_casual,
  COUNT(*) AS trips,
  round(AVG(ride_length_min), 2) AS avg_min
FROM trips_clean
GROUP BY rideable_type, member_casual
ORDER BY rideable_type, member_casual;

-- 5e. Hour of the day.
SELECT start_hour, member_casual, COUNT(*) AS trips
FROM trips_clean
GROUP BY start_hour, member_casual
ORDER BY start_hour, member_casual;

-- 5f. Top 10 start stations, casual riders (trips with no station name excluded).
SELECT start_station_name, COUNT(*) AS trips
FROM trips_clean
WHERE member_casual = 'casual' AND start_station_name IS NOT NULL
GROUP BY start_station_name
ORDER BY trips DESC
LIMIT 10;

-- 5g. Top 10 start stations, members.
SELECT start_station_name, COUNT(*) AS trips
FROM trips_clean
WHERE member_casual = 'member' AND start_station_name IS NOT NULL
GROUP BY start_station_name
ORDER BY trips DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- 6. EXPORT SUMMARY TABLES FOR TABLEAU
-- ---------------------------------------------------------------------
-- Create the Outputs folder first, and adjust the paths.
COPY (SELECT member_casual, COUNT(*) AS trips, round(AVG(ride_length_min), 2) AS avg_min, round(median(ride_length_min), 2) AS median_min FROM trips_clean GROUP BY member_casual)
  TO 'C:\path\to\Outputs\ride_length.csv' (HEADER, DELIMITER ',');

COPY (SELECT member_casual, day_num, day_of_week, COUNT(*) AS trips, round(AVG(ride_length_min), 2) AS avg_min FROM trips_clean GROUP BY member_casual, day_num, day_of_week ORDER BY member_casual, day_num)
  TO 'C:\path\to\Outputs\by_day.csv' (HEADER, DELIMITER ',');

COPY (SELECT month, member_casual, COUNT(*) AS trips, round(AVG(ride_length_min), 2) AS avg_min FROM trips_clean GROUP BY month, member_casual ORDER BY month, member_casual)
  TO 'C:\path\to\Outputs\by_month.csv' (HEADER, DELIMITER ',');

COPY (SELECT rideable_type, member_casual, COUNT(*) AS trips, round(AVG(ride_length_min), 2) AS avg_min FROM trips_clean GROUP BY rideable_type, member_casual ORDER BY rideable_type, member_casual)
  TO 'C:\path\to\Outputs\by_bike.csv' (HEADER, DELIMITER ',');

COPY (SELECT start_hour, member_casual, COUNT(*) AS trips FROM trips_clean GROUP BY start_hour, member_casual ORDER BY start_hour, member_casual)
  TO 'C:\path\to\Outputs\by_hour.csv' (HEADER, DELIMITER ',');

COPY (
  (SELECT 'casual' AS member_casual, start_station_name, COUNT(*) AS trips FROM trips_clean WHERE member_casual = 'casual' AND start_station_name IS NOT NULL GROUP BY start_station_name ORDER BY trips DESC LIMIT 10)
  UNION ALL
  (SELECT 'member' AS member_casual, start_station_name, COUNT(*) AS trips FROM trips_clean WHERE member_casual = 'member' AND start_station_name IS NOT NULL GROUP BY start_station_name ORDER BY trips DESC LIMIT 10)
) TO 'C:\path\to\Outputs\top_stations.csv' (HEADER, DELIMITER ',');
