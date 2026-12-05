-- Pergunta 7: como os clientes pagam, e quanto parcelam?
-- Um pedido pode ter mais de um pagamento (ex.: cartão + voucher),
-- por isso contamos pedidos distintos em cada meio.
WITH pagamentos AS (
    SELECT p.*
    FROM order_payments AS p
    JOIN pedidos_entregues USING (order_id)
    WHERE p.payment_type <> 'not_defined'
)
SELECT
    payment_type                                                AS meio_pagamento,
    COUNT(DISTINCT order_id)                                    AS pedidos,
    ROUND(100 * COUNT(DISTINCT order_id)
              / (SELECT COUNT(DISTINCT order_id) FROM pagamentos), 1) AS pedidos_pct,
    ROUND(SUM(payment_value), 2)                                AS valor_pago,
    ROUND(AVG(payment_value), 2)                                AS valor_medio,
    ROUND(AVG(payment_installments), 1)                         AS parcelas_media,
    ROUND(100 * AVG(CAST(payment_installments > 1 AS INTEGER)), 1) AS parcelados_pct
FROM pagamentos
GROUP BY payment_type
ORDER BY pedidos DESC;
