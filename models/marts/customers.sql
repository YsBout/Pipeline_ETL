with orders as (
    select customer_id, min(order_date) as first_order, max(order_date) as last_order,
           count(*) as number_of_orders
    from {{ ref('stg_orders') }}
    group by customer_id
),

payments as (
    select o.customer_id, sum(p.amount) as lifetime_value
    from {{ ref('stg_payments') }} p
    join {{ ref('stg_orders') }} o on o.order_id = p.order_id
    group by o.customer_id
)

select
    c.customer_id,
    c.first_name,
    c.last_name,
    orders.first_order,
    orders.last_order,
    coalesce(orders.number_of_orders, 0) as number_of_orders,
    coalesce(payments.lifetime_value, 0) as lifetime_value
from {{ ref('stg_customers') }} c
left join orders on orders.customer_id = c.customer_id
left join payments on payments.customer_id = c.customer_id
