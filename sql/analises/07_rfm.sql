-- Pergunta 6: segmentação RFM (recência, frequência e valor) dos clientes.
-- Data de referência: o dia seguinte à última compra do período.
WITH referencia AS (
    SELECT CAST(MAX(order_purchase_timestamp) AS DATE) + 1 AS data_ref
    FROM pedidos_entregues
),
por_cliente AS (
    SELECT
        vp.customer_unique_id,
        date_diff('day', CAST(MAX(pe.order_purchase_timestamp) AS DATE), r.data_ref) AS recencia_dias,
        COUNT(*)              AS frequencia,
        SUM(vp.valor_total)   AS valor
    FROM valor_pedidos AS vp
    JOIN pedidos_entregues AS pe USING (order_id)
    CROSS JOIN referencia AS r
    GROUP BY vp.customer_unique_id, r.data_ref
),
notas AS (
    SELECT
        *,
        -- Notas de 1 a 5 por quintil; 5 = melhor. CUME_DIST dá a fração de clientes
        -- até aquele valor, então clientes empatados recebem a mesma nota.
        -- (Com NTILE, empates seriam divididos ao acaso e o resultado mudaria a cada execução.)
        CAST(CEIL(5 * CUME_DIST() OVER (ORDER BY recencia_dias DESC)) AS INTEGER) AS nota_r,
        CAST(CEIL(5 * CUME_DIST() OVER (ORDER BY valor)) AS INTEGER)              AS nota_v
    FROM por_cliente
),
segmentos AS (
    SELECT
        *,
        -- 97% dos clientes compram uma vez só, então a frequência não cabe em 5 grupos:
        -- ela entra como "comprou mais de uma vez ou não".
        CASE
            WHEN frequencia >= 2 AND nota_r >= 4             THEN '1. Fiéis ativos'
            WHEN frequencia >= 2                             THEN '2. Fiéis sumidos'
            WHEN nota_r >= 4 AND nota_v >= 4                 THEN '3. Novos de alto valor'
            WHEN nota_r >= 4                                 THEN '4. Novos'
            WHEN nota_r <= 2 AND nota_v >= 4                 THEN '5. Alto valor em risco'
            ELSE                                                  '6. Inativos'
        END AS segmento
    FROM notas
)
SELECT
    segmento,
    COUNT(*)                                            AS clientes,
    ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)    AS clientes_pct,
    ROUND(SUM(valor), 2)                                AS receita,
    ROUND(100 * SUM(valor) / SUM(SUM(valor)) OVER (), 1) AS receita_pct,
    ROUND(AVG(recencia_dias))                           AS recencia_media_dias,
    ROUND(AVG(valor), 2)                                AS valor_medio
FROM segmentos
GROUP BY segmento
ORDER BY segmento;
