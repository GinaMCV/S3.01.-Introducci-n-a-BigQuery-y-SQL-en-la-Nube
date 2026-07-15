
#NIVEL 1

/* Ejercicio 1: Arquitectura de Datos (Lógica vs. Física)

 /*Dataset Físico sprint3_silver → Capa Lógica Silver (Datos Limpios)
o	Función: Datos limpios, tipados y deduplicados.
o	Método: Utiliza código SQL (CREATE SCHEMA).*/

CREATE SCHEMA sprint3_silver
OPTIONS(
  location = 'EU'
);


/* Ejercicio 2: Ingesta en Capa Bronze (Conexión DDL) 
Escribe y ejecuta las sentencias CREATE EXTERNAL TABLE para conectar los siguientes archivos al dataset sprint3_bronce .*/

CREATE OR REPLACE EXTERNAL TABLE sprint3-analytics-gina-caicedo.sprint3_bronze.transactions_raw
OPTIONS (
  format = 'CSV',
  uris = ['gs://bootcamp-data-analytics-public/ERP/transactions.csv'], 
  field_delimiter = ';',
  skip_leading_rows = 1 );

CREATE OR REPLACE  EXTERNAL TABLE `sprint3-analytics-gina-caicedo.sprint3_bronze.american_users_raw`
OPTIONS (
  format = 'CSV',
  uris = ['gs://bootcamp-data-analytics-public/CRM/american_users.csv'],
  skip_leading_rows = 1
);


CREATE OR REPLACE EXTERNAL TABLE `sprint3-analytics-gina-caicedo.sprint3_bronze.european_users_raw`
OPTIONS (
  format = 'CSV',
  uris = ['gs://bootcamp-data-analytics-public/CRM/european_users.csv'],
  skip_leading_rows = 1
);


CREATE OR REPLACE EXTERNAL TABLE `sprint3-analytics-gina-caicedo.sprint3_bronze.credit_cards_raw`
OPTIONS (
  format = 'CSV',
  uris = ['gs://bootcamp-data-analytics-public/CRM/credit_cards.csv'],
  skip_leading_rows = 1
);

CREATE OR REPLACE EXTERNAL TABLE `sprint3-analytics-gina-caicedo.sprint3_bronze.companies_raw`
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


/* Ejercicio 4: Arquitectura y Rendimiento. Materialización de Datos (Asistido por IA)
a)	Materialización de Datos (Asistido por IA)
Tarea: Crea una tabla nueva llamada sprint3_bronze.transactions_raw_native que sea una copia exacta de tu tabla externa transactions_raw.*/

CREATE OR REPLACE TABLE `sprint3-analytics-gina-caicedo.sprint3_bronze.transactions_raw_native`
AS
SELECT * FROM `sprint3-analytics-gina-caicedo.sprint3_bronze.transactions_raw`;


/*b) Auditoría de Costes
Tarea: Diseñar una prueba para comparar el coste de leer una sola columna (ej: id) en la tabla externa vs. la tabla nativa. Utiliza los Bytes procesados y los Bytes facturados para realizar la comparación.  */

SELECT id
FROM `sprint3-analytics-gina-caicedo.sprint3_bronze.transactions_raw`;

SELECT id
FROM `sprint3-analytics-gina-caicedo.sprint3_bronze.transactions_raw_native`;


/* c) El peligro del LIMIT
¿LIMITE ahorra datos procesados en BIGQUERY?
Tarea: Haga un LIMIT 10 sobre la tabla transactions_raw_native y la tabla transactions_raw */
SELECT id
FROM `sprint3-analytics-gina-caicedo.sprint3_bronze.transactions_raw`
LIMIT 10;


SELECT id
FROM `sprint3-analytics-gina-caicedo.sprint3_bronze.transactions_raw_native`
LIMIT 10;


/* Ejercicio 5: Adaptación de Sintaxis (Reporting)
Tu jefe quiere saber cuáles fueron los 5 días con mayores ingresos del año 2021. */

SELECT CAST(timestamp AS TIMESTAMP) AS fecha, SUM(amount) AS ingresos
FROM `sprint3-analytics-gina-caicedo.sprint3_bronze.transactions_raw_native`
WHERE EXTRACT(YEAR FROM CAST(timestamp AS TIMESTAMP)) = 2021
GROUP BY fecha
ORDER BY ingresos DESC
LIMIT 5;


/* Ejercicio 6: Consultas Complejas
Necesitamos un informe que cruce datos.

/*Tarea: Lista el nombre, país y fecha de las transacciones realizadas por empresas que realizaron operaciones entre 100 y 200 euros 
en alguna de estas fechas: 29-04-2015, 20-07-2018 o 13-03-2024. */

SELECT c.company_name, c.country, CAST(t.timestamp AS TIMESTAMP) AS fecha, t.amount
FROM `sprint3-analytics-gina-caicedo.sprint3_bronze.companies_raw` AS c
JOIN `sprint3-analytics-gina-caicedo.sprint3_bronze.transactions_raw` AS t
ON c.id = t.business_id
WHERE (t.amount BETWEEN 100 AND 200) AND DATE(CAST(t.timestamp AS TIMESTAMP)) IN ('2015-04-29', '2018-07-20', '2024-03-13');




#Nivel 2: Limpieza y Transformación (ELT)


/* Ejercicio 1: Limpieza de Productos (Data Quality)
Crearemos la capa limpia ("Silver") para los productos. Tienes la tabla sprint3_bronze.products_raw cargada desde el CSV. El equipo de Data Governance te pide crear una tabla de productos limpia a sprint3_silver.products_clean que cumpla estas reglas de calidad:
•	» Estandarización de Nombres : La columna original id es ambigua; renombrarla a product_id. La columna product_name simplifícala a name.
•	» Limpieza de IDs : El campo warehouse_id tiene el formato antiguo "WH-4". Elimina el prefijo "WH-" y convierte el valor en número entero (INT64).
•	» Garantía de Precio : Asegúrate de que price es un número (FLOAT64), sin símbolos de moneda.
•	» Demás columnas : Conserva el campo weight (peso) tal cual.*/

CREATE OR REPLACE TABLE `sprint3-analytics-gina-caicedo.sprint3_silver.products_clean`
AS 
SELECT id AS product_id, product_name AS name,CAST(price AS FLOAT64) AS price, colour, weight, 
SAFE_CAST(REPLACE(warehouse_id, 'WH-', '') AS INT64) AS warehouse_id, category, brand, cost, launch_date, 
FROM `sprint3-analytics-gina-caicedo.sprint3_bronze.products_raw`;



/* Ejercicio 2: Creación de Transacciones Limpias (Capa Silver)
Escenario: La tabla transactions_raw (Bronze) es insegura: el importe (amount) podría tener letras, las coordenadas podrían fallar y la fecha es un texto difícil de filtrar. Crearemos la mesa definitiva sprint3_silver.transactions_clean que garantice lo siguiente.
•	» Estandarización de Nombres : La columna original id es ambigua; renombrarla a transaction_id. 
•	» Robustez en Importes : Utiliza SAFE_CAST en el campo amount. Si falla, sustitúyelo por 0 (usando IFNULL).
•	» Fechas Reales : Convierte el campo timestamp (que es STRING) a tipo TIMESTAMP real.
•	» Coordenadas : Asegura que lat y longitud sean FLOAT64 (utiliza SAFE_CAST para seguridad).
•	» Desglose de Productos: Transforma la cadena de texto product_ids en un ARRAY de enteros .
o	 Input: "1, 2, 3" (String)
o	Output: [1, 2, 3] (Array/Lista de enteros)
•	» Resto de campos : Manténlos igual.*/

CREATE OR REPLACE TABLE `sprint3-analytics-gina-caicedo.sprint3_silver.transactions_clean`
AS
SELECT id AS transaction_id, card_id, business_id,CAST(timestamp AS TIMESTAMP) AS timestamp, 
IFNULL(SAFE_CAST(amount AS FLOAT64), 0) AS amount, declined, 
ARRAY(SELECT CAST(p AS INT64) FROM UNNEST(SPLIT(product_ids, ',')) AS p) AS product_ids,  user_id, 
IFNULL(SAFE_CAST(lat AS FLOAT64 ), 0) AS lat, IFNULL(SAFE_CAST(longitude AS FLOAT64), 0) AS longitude
FROM `sprint3-analytics-gina-caicedo.sprint3_bronze.transactions_raw_native`;


/*Ejercicio 3: Unificación de Usuarios (UNION)
Tenemos a los usuarios fragmentados por región.
Tarea: Crea la tabla sprint3_silver.users_combined. Utiliza UNION ALLpara unificar a los usuarios de EE.UU. y Europa en una única lista maestra. Añade una columna calculada origin para saber de dónde vienen.
•	» Estandarización de Nombres : La columna original id es ambigua; renombrarla a user_id.*/

CREATE OR REPLACE TABLE `sprint3-analytics-gina-caicedo.sprint3_silver.users_combined`
AS
SELECT id AS user_id , name, surname, phone, email, birth_date, country, city, postal_code, address, "american" AS continent
FROM `sprint3-analytics-gina-caicedo.sprint3_bronze.american_users_raw`
UNION ALL
SELECT id AS user_id , name, surname, phone, email, birth_date, country, city, postal_code, address, "european" AS continent
FROM `sprint3-analytics-gina-caicedo.sprint3_bronze.european_users_raw`;



/*Ejercicio 4: Materialización de Compañías y Tarjetas de Crédito
Escenario: Para completar el modelo de datos en la capa Silver, nos faltan dos dimensiones clave que actualmente dependen de archivos CSV externos: Compañías y Tarjetas de Crédito . No podemos depender de archivos sueltos para el análisis final. Debemos importar estos datos en tablas nativas (Silver) y aprovechar para corregir formatos.
Tareas:
•	» 1. Crea la tabla sprint3_silver.companies_clean. Copia los datos tal cual, pero asegúrate de que sea una tabla nativa de BigQuery (no una vista externa).*/

CREATE OR REPLACE TABLE `sprint3-analytics-gina-caicedo.sprint3_silver.companies_clean`
AS
SELECT id AS company_id, company_name, phone, email, country, website
FROM `sprint3-analytics-gina-caicedo.sprint3_bronze.companies_raw`;



/*•	» 2. Crea la tabla sprint3_silver.credit_cards_clean. Copia los datos tal cual, pero asegúrate de que sea una tabla nativa de BigQuery (no una vista externa).
Si es necesario, renombrar el id según corresponda.*/

CREATE OR REPLACE TABLE `sprint3-analytics-gina-caicedo.sprint3_silver.credit_cards_clean`
AS
SELECT id AS cards_id,user_id, iban, pan, pin, cvv, track1, track2,expiring_date 
FROM `sprint3-analytics-gina-caicedo.sprint3_bronze.credit_cards_raw`;


#Nivel 3: Presentación de Datos y Creación de Vistas

/*Ejercicio 1: La Vista de Marketing (Lógica de Negocio)
Marketing necesita segmentar a los clientes corporativos, pero no saben hacer JOINs. Su tarea es dejarles la información preparada.
Tarea: Crea una vista llamada sprint3_gold.v_marketing_kpis que muestre la siguiente información para cada compañía:
•	» Nombre de la compañía, Teléfono y País (origen: companies_clean).
•	» Media de compra (AVG(amount) de transactions_clean).
•	» Clasificación de Cliente (Lógica) :
o	Crea una columna calculada llamada client_tier.
o	Si la media de compra es superior a 260 €, etiqueta como "Premium”.
o	Si es igual o inferior, etiqueta como "Standard”.*/


CREATE OR REPLACE VIEW `sprint3-analytics-gina-caicedo.sprint3_gold.v_marketing_kpis`
AS
SELECT c.company_name, c.phone, c.country,  ROUND(AVG(t.amount)) AS media_compra, 
CASE WHEN AVG(t.amount) > 260 THEN 'Premium' ELSE 'Standard' END AS client_tier
FROM `sprint3-analytics-gina-caicedo.sprint3_silver.companies_clean` AS c
JOIN `sprint3-analytics-gina-caicedo.sprint3_silver.transactions_clean` AS t
ON company_id = business_id
GROUP BY company_id,c.company_name, c.phone, c.country;

/* Entrega:
Realiza una consulta SELECT *sobre tu nueva vista, ordenando los resultados para que aparezcan primero los clientes "Premium" y, dentro de éstos, los que tengan mayor promedio de compra.*/

SELECT *
FROM `sprint3-analytics-gina-caicedo.sprint3_gold.v_marketing_kpis`
ORDER BY media_compra DESC;



/*Ejercicio 2: Ranking de Productos (La Potencia de los Arrays)
Objetivo: Crea la tabla sprint3_gold.product_sales_ranking que contenga el inventario completo de productos y cuántas veces se ha vendido cada uno.
Requisitos del Informe:
•	» Detalle del Producto: Debe incluir product_id, name, price y color (vienen de la tabla products_clean).
•	» Métrica de Negocio: Una columna nueva total_sold que cuente cuántas veces aparece este producto en las transacciones.
•	» Integridad: Deben aparecer todos los productos, incluso los que tienen 0 ventas (quizás es necesario descatalogarlos).
Pista Técnica:
•	» En transactions_clean, los productos están "encapsulados" dentro de un Array por cada transacción.
•	» Primero necesitarás "allanar" la tabla de transacciones usando UNNEST(product_ids) para poder contar los productos individualmente.
•	» Después, haz un cruce (LEFT JOIN) empezando por la mesa de productos para no perder aquellos que nunca se han vendido.*/


CREATE OR REPLACE TABLE `sprint3-analytics-gina-caicedo.sprint3_gold.product_sales_ranking`
AS
SELECT p.product_id, p.name, p.price, p.colour, COUNT(tp.product_id) AS total_sold
FROM `sprint3-analytics-gina-caicedo.sprint3_silver.products_clean` AS p
LEFT JOIN ( 
SELECT transaction_id, product_id
FROM `sprint3-analytics-gina-caicedo.sprint3_silver.transactions_clean`, UNNEST(product_ids) AS product_id
) AS tp
ON p.product_id = tp.product_id
GROUP BY p.product_id, p.name, p.price, p.colour
ORDER BY total_sold DESC;

