# Hospital Data Warehouse

This project loads five hospital data files into a SQL Server data warehouse with SSIS, checks every row on the way, and reports on the results in Power BI. The main question is how much of the hospital's cost is paid by insurance and how much is left uncovered.

The data is [Hospital Patient Records](https://mavenanalytics.io/data-playground/hospital-patient-records) from Maven Analytics. It's synthetic, so none of the patients are real.

![Power BI overview page](docs/images/power-bi-overview.png)

## How it works

![Pipeline from the source files to Power BI](docs/images/pipeline.png)

1. **Staging:** SSIS copies the files into SQL Server as text, so no row is lost because of its format.
2. **Cleaning:** SQL views trim the text, repair ZIP codes, remove digits from names and number the duplicates.
3. **Loading:** SSIS converts the types, finds the keys and sends invalid rows to a reject table with a reason.
4. **Checking:** a stored procedure stops the load if any row was neither loaded nor rejected.

| Table | Rows read | Loaded | Rejected | Reason |
|---|---:|---:|---:|---|
| Encounters | 27,891 | 27,802 | 89 | The total claim is lower than the base cost |
| Procedures | 47,701 | 47,655 | 46 | Their encounter was rejected |

The load can be run again safely. Each run starts from empty tables and gets its own ID in the audit table.

## Database design

The warehouse is a star schema with two fact tables and six dimensions. Foreign keys, unique constraints and check constraints repeat the main load rules, so the database refuses bad rows even if the SSIS package changes.

![Star schema](docs/images/star-schema.png)

## Main findings

- **Uninsured patients account for almost half of the cost:** $49.3M of $101.5M, with nothing covered.
- **Insurance paid 30.6% of all claims,** which leaves $70.4M uncovered.
- **Urgent care is mostly unpaid:** 87% of its cost isn't covered.
- **The average visit length is misleading:** the average is 436 minutes, but the median is 15, because 75 visits last more than a day.

## Run it

You need SQL Server, and Visual Studio with the SQL Server Integration Services extension.

1. Clone the repository:

   ```
   git clone https://github.com/RannaKhaled/Hospital-Data-Warehouse.git
   ```

2. Download the dataset and put the files in `C:\HospitalData`. Save `patients.csv` as `patients.xlsx` and name its sheet `in`, because the package reads that table from Excel.
3. Run `sql/01_Create_Database.sql`, then `sql/02_ETL_Procedures.sql`. Script 01 deletes and recreates the project's tables if they already exist in `HospitalDW`.
4. Add `ssis/HospitalDW_ETL2.dtsx` to an Integration Services project, set the `localhost.HospitalDW` connection to your server, and run it.
5. Run `sql/03_Validation_Queries.sql` to check the load.
6. Run `sql/04_Constraint_Tests.sql`. It tries seven invalid changes and undoes each one. All seven should print `PASS`.

![The SSIS package after a successful run](docs/images/ssis-control-flow.png)

## Files

```
sql/01_Create_Database.sql      tables, constraints and cleaning views
sql/02_ETL_Procedures.sql       prepare, log and check each load
sql/03_Validation_Queries.sql   row counts, data quality and cost totals
sql/04_Constraint_Tests.sql     seven tests of the database rules
ssis/HospitalDW_ETL2.dtsx       SSIS package with 14 steps
docs/images/                    diagrams and screenshots
```

The Power BI file isn't included. The first image shows its overview page.

## About

A university team project for a Data Management course.
