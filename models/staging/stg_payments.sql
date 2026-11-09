select distinct
    id as payment_id,
    order_id,
    payment_method,
    cast(amount as numeric) / 100 as amount
from {{ source('jaffle', 'payments') }}
where cast(amount as numeric) <= 99999999.99