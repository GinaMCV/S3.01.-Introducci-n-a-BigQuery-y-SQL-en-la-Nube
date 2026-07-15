CREATE SCHEMA sprint3_silver
OPTIONS(
  location = 'EU'
);

CREATE EXTERNAL TABLE sprint3-analytics-gina-caicedo.sprint3_bronze.transactions_raw
OPTIONS (
  format = 'CSV',
  uris = ['gs://bootcamp-data-analytics-public/ERP/transactions.csv'], 
  field_delimiter = ';',
  skip_leading_rows = 1 );

CREATE  EXTERNAL TABLE `sprint3-analytics-gina-caicedo.sprint3_bronze.american_users_raw`
OPTIONS (
  format = 'CSV',
  uris = ['gs://bootcamp-data-analytics-public/CRM/american_users.csv'],
  skip_leading_rows = 1
);


CREATE EXTERNAL TABLE `sprint3-analytics-gina-caicedo.sprint3_bronze.european_users_raw`
OPTIONS (
  format = 'CSV',
  uris = ['gs://bootcamp-data-analytics-public/CRM/european_users.csv'],
  skip_leading_rows = 1
);


CREATE EXTERNAL TABLE `sprint3-analytics-gina-caicedo.sprint3_bronze.credit_cards_raw`
OPTIONS (
  format = 'CSV',
  uris = ['gs://bootcamp-data-analytics-public/CRM/credit_cards.csv'],
  skip_leading_rows = 1
);

CREATE EXTERNAL TABLE `sprint3-analytics-gina-caicedo.sprint3_bronze.companies_raw`
(
  id STRING,
  company_name STRING,
  phone STRING,
  email STRING,
  country STRING,
  website STRING
)
OPTIONS (
  format = 'CSV',
  uris = ['gs://bootcamp-data-analytics-public/ERP/companies.csv'],
  skip_leading_rows = 1
);






