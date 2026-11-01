-- Lignes de stg_orders écartées par le pipeline auto-réparateur : customer_id est nul.
-- À examiner puis corriger à la source.
SELECT
    id AS order_id,
    user_id AS customer_id,
    -- Conversion explicite de la date en format DATE avant utilisation de strftime
    CAST(order_date AS DATE) AS order_date,
    status
FROM {{ source('jaffle', 'orders') }}
where user_id is null