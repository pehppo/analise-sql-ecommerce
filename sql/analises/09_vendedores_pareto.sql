-- Pergunta 8: a receita está concentrada em poucos vendedores? (curva de Pareto)
WITH por_vendedor AS (
    SELECT i.seller_id, SUM(i.preco) AS receita
    FROM itens AS i
    JOIN pedidos_entregues USING (order_id)
    GROUP BY i.seller_id
),
acumulado AS (
    SELECT
        seller_id,
        receita,
        ROW_NUMBER() OVER (ORDER BY receita DESC, seller_id)                     AS posicao,
        COUNT(*) OVER ()                                              AS total_vendedores,
        SUM(receita) OVER (ORDER BY receita DESC, seller_id)
            / SUM(receita) OVER ()                                    AS receita_acumulada
    FROM por_vendedor
)
-- Uma linha por faixa de vendedores: os 1%, 5%, 10%, 20% e 50% que mais vendem
SELECT
    faixa.pct_vendedores                                AS top_vendedores_pct,
    MAX(posicao)                                        AS vendedores,
    ROUND(100 * MAX(receita_acumulada), 1)              AS receita_acumulada_pct
FROM acumulado
JOIN (VALUES (1), (5), (10), (20), (50)) AS faixa(pct_vendedores)
  ON posicao <= CEIL(total_vendedores * faixa.pct_vendedores / 100.0)
GROUP BY faixa.pct_vendedores
ORDER BY faixa.pct_vendedores;
