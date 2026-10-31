-- Remet la zone brute dans son état d'origine (copie intacte du schéma pristine).
drop table if exists raw.customers, raw.orders, raw.payments;
create table raw.customers as table pristine.customers;
create table raw.orders as table pristine.orders;
create table raw.payments as table pristine.payments;
grant select on all tables in schema raw to dbt, autorepair_reader;
