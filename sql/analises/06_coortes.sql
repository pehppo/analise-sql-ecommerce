-- Pergunta 5b: análise de coorte. Dos clientes que fizeram a primeira compra em cada mês,
-- quantos % voltaram a comprar 1, 2, 3... meses depois?
WITH primeira_compra AS (
    SELECT customer_unique_id, MIN(mes_compra) AS mes_coorte
    FROM pedidos_entregues
    GROUP BY customer_unique_id
),
atividade AS (
    SELECT DISTINCT
        pc.mes_coorte,
        pe.customer_unique_id,
        date_diff('month', pc.mes_coorte, pe.mes_compra) AS meses_depois
    FROM pedidos_entregues AS pe
    JOIN primeira_compra AS pc USING (customer_unique_id)
),
tamanho_coorte AS (
    SELECT mes_coorte, COUNT(*) AS clientes
    FROM primeira_compra
    GROUP BY mes_coorte
)
SELECT
    a.mes_coorte,
    t.clientes,
    a.meses_depois,
    COUNT(*)                                       AS clientes_ativos,
    ROUND(100 * COUNT(*) / t.clientes, 2)          AS retencao_pct
FROM atividade AS a
JOIN tamanho_coorte AS t USING (mes_coorte)
WHERE a.meses_depois BETWEEN 1 AND 6
GROUP BY a.mes_coorte, t.clientes, a.meses_depois
ORDER BY a.mes_coorte, a.meses_depois;
