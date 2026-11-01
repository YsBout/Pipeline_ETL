SELECT
    id AS order_id,
    user_id AS customer_id,
    -- Conversion de la date en format YYYY-MM-DD pour éviter les erreurs de parsing
    STRFTIME('%Y-%m-%d', CAST(order_date AS DATE)) AS order_date,
    status
FROM {{ source('jaffle', 'orders') }}