select
    id as payment_id,
    order_id,
    payment_method,
    cast(amount_cents as numeric) / 100 as amount
from {{ source('jaffle', 'payments') }}
