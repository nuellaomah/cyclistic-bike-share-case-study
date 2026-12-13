# Cyclistic Bike-Share Case Study

**How do annual members and casual riders use bikes differently?**

I analyzed 12 months of public Divvy trip data (October 2025 to September 2026, 6,007,154 trips after cleaning) for a fictional marketing team. The goal was to understand how annual members and casual riders differ, so the team can design a strategy to convert casual riders into members. I cleaned and analyzed the data in SQL with DuckDB, and built an interactive dashboard in Tableau Public.

- **Interactive dashboard:** [View on Tableau Public](YOUR_TABLEAU_LINK)
- **Full report:** [Cyclistic_Case_Study_Report.pdf](report/Cyclistic_Case_Study_Report.pdf)
- **SQL:** [cyclistic_analysis.sql](sql/cyclistic_analysis.sql)

## Business task

Identify how annual members and casual riders use Cyclistic bikes differently, so the marketing team can design strategies to convert casual riders into annual members. Stakeholders: the director of marketing, the marketing analytics team and the executive team.

## Data

- **Source:** public Divvy system data, published by Motivate International Inc. under a license (see the Divvy system data page). Cyclistic is the fictional company name used by the case study.
- **Period:** October 2025 to September 2026, 12 complete months in a row, so every season is covered.
- **Structure:** one file per month, one row per trip, 13 columns (ride_id, rideable_type, started_at, ended_at, start and end station names and ids, start and end coordinates, member_casual).
- **Privacy:** no personally identifiable information, so it is not possible to tell where riders live or whether someone bought several passes.
- The raw files are not included in this repository because of their size. They can be downloaded from the Divvy system data page.

## Tools

- **DuckDB** (SQL) for combining 12 files (about 6 million rows), cleaning and analysis. Excel could not hold the full data, and BigQuery's free upload limit was too small for the monthly files.
- **Tableau Public** for the charts and dashboard.

## Cleaning summary

| Step | Result |
|---|---|
| Combined 12 monthly CSV files | 6,171,785 rows, 13 columns |
| Exact duplicate rows removed | 35 |
| Trips outside Oct 2025 to Sep 2026 removed | 71 |
| Rides shorter than 1 minute or longer than 24 hours, and rides with zero or negative length, removed | all removed (zero or negative: 29; under 1 minute: 159,192; over 24 hours: 5,324) |
| **Clean table** | **6,007,154 rows (about 2.7% removed)** |

Added columns: ride length (seconds and minutes), day of week, month and start hour. About 21% of trips have no start station name and about 22% have no end station name. All blank start stations are electric bike trips, so those rows were kept and left out only of station-level analysis.

## Key findings

Members make up about 65% of trips (3,896,850) and casual riders about 35% (2,110,304).

### When: weekdays vs weekends

![Trips by day of week](images/trips_by_day.png)

Members ride mostly on weekdays, peaking Tuesday to Thursday. Casual riders peak on Saturday, and weekends make up about 37% of their trips against about 23% for members.

### When: seasons

![Trips by month](images/trips_by_month.png)

Casual trips fall about 14 times from summer to winter (345,551 in July to 23,878 in January), against about 5 times for members. Casual riders are about 41% of trips in July but only about 18% in January.

### When: time of day

![Trips by hour](images/trips_by_hour.png)

Members peak at 8 am and 5 pm, which is consistent with commuting. Casual riders have no morning rush and build to a single late-afternoon peak.

### How long: bike type

![Ride length by bike type](images/ride_length_by_bike.png)

Casual riders' trips are longer: 18.2 minutes on average against 12.2 for members (median 11.2 against 8.7). The gap is largest on classic bikes, where casual riders average 28.6 minutes against 13.9 for members.

### Where: start stations

![Top start stations](images/top_stations.png)

Casual riders' busiest stations are lakefront locations and attractions, led by Navy Pier (49,557 trips). Members' busiest stations are spread across downtown streets such as Canal St, Clinton St and Wells St, led by Canal St & Madison St (22,694 trips). No station appears in both top-10 lists. Trips with no recorded start station are excluded.

## Recommendations

1. **Focus the campaign on where and when casual riders ride.** Run membership promotions at the busiest casual stations (Navy Pier, DuSable Lake Shore Dr & Monroe St, Michigan Ave & Oak St) on summer weekends, for example with signs at docks and QR codes to a sign-up page.
2. **Test a more flexible membership, such as a weekend or seasonal pass.** Casual riding is far more seasonal than member riding and is highest at weekends, so a full annual plan may not look worthwhile to these riders. A pilot would show whether a cheaper option converts more of them.
3. **Show casual riders what they would save on longer rides.** Casual trips are longer, especially on classic bikes, so a pricing comparison for a typical casual ride could make the value of membership clear. This needs the real pricing, which is not in the data.

## Limits of the data

- No rider identity, so it is not possible to tell whether a casual rider rides often or once, or whether they live in Chicago or are visitors.
- No pricing or reasons for choosing a plan, so the recommendations are hypotheses to test.
- About 21% of trips have no start station, so station findings exclude them.
- Data that would help: ticket prices, how often individual casual riders ride (without personal details), and survey answers on why casual riders have not joined.

## Repository contents

- `sql/cyclistic_analysis.sql`: all queries used for loading, checking, cleaning, analysis and export
- `report/`: the full case study report (PDF)
- `images/`: chart screenshots used in this README
- `summary_tables/`: the small summary CSVs used for the Tableau charts
