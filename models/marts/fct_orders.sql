{{ config(materialized='table') }}
select
    order_id,
    amount_eur
from {{ ref('stg_orders') }}
