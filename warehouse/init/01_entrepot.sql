-- Entrepôt d'essai : zone brute (raw) chargée depuis les CSV Jaffle Shop, schéma analytics
-- construit par dbt, et un rôle en lecture seule pour le pipeline auto-réparateur.

create schema raw;
create schema analytics;

-- Zone d'atterrissage : colonnes en texte, comme un chargement brut depuis des fichiers.
create table raw.customers (id integer, first_name text, last_name text);
create table raw.orders (id integer, user_id integer, order_date text, status text);
create table raw.payments (id integer, order_id integer, payment_method text, amount text);

\copy raw.customers from '/data/raw_customers.csv' with (format csv, header true)
\copy raw.orders from '/data/raw_orders.csv' with (format csv, header true)
\copy raw.payments from '/data/raw_payments.csv' with (format csv, header true)

-- Copie intacte des données : les scénarios de panne s'en servent pour tout remettre en état.
create schema pristine;
create table pristine.customers as table raw.customers;
create table pristine.orders as table raw.orders;
create table pristine.payments as table raw.payments;

-- dbt écrit dans analytics ; l'auto-réparateur ne fait que lire (échantillons).
create role dbt login password 'dbt';
grant usage, create on schema analytics to dbt;
grant usage on schema raw to dbt;
grant select on all tables in schema raw to dbt;

create role autorepair_reader login password 'lecture-seule';
grant usage on schema raw, analytics to autorepair_reader;
grant select on all tables in schema raw to autorepair_reader;
alter default privileges for role dbt in schema analytics grant select on tables to autorepair_reader;
