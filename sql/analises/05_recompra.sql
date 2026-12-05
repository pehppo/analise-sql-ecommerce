-- Pergunta 5a: quantos clientes voltam a comprar, e depois de quanto tempo?
WITH compras AS (
    SELECT
        customer_unique_id,
        order_purchase_timestamp,
        ROW_NUMBER() OVER (PARTITION BY customer_unique_id
                           ORDER BY order_purchase_timestamp) AS numero_compra
    FROM pedidos_entregues
),
por_cliente AS (
    SELECT
        customer_unique_id,
        COUNT(*) AS pedidos,
        date_diff('day',
                  MIN(order_purchase_timestamp) FILTER (WHERE numero_compra = 1),
                  MIN(order_purchase_timestamp) FILTER (WHERE numero_compra = 2)) AS dias_ate_segunda_compra
    FROM compras
    GROUP BY customer_unique_id
)
SELECT
    COUNT(*)                                                    AS clientes,
    COUNT(*) FILTER (WHERE pedidos >= 2)                        AS clientes_que_recompraram,
    ROUND(100 * AVG(CAST(pedidos >= 2 AS INTEGER)), 2)          AS taxa_recompra_pct,
    ROUND(AVG(pedidos), 3)                                      AS pedidos_por_cliente,
    -- MEDIAN ignora os nulos (clientes que compraram uma vez só)
    MEDIAN(dias_ate_segunda_compra)                             AS mediana_dias_ate_segunda_compra
FROM por_cliente;
