-- Pergunta 2: quais categorias concentram a receita de produtos?
-- Aqui a receita é só o preço dos produtos: o frete não pertence à categoria.
WITH por_categoria AS (
    SELECT
        i.categoria,
        COUNT(DISTINCT i.order_id) AS pedidos,
        COUNT(*)                   AS itens,
        SUM(i.preco)               AS receita
    FROM itens AS i
    JOIN pedidos_entregues USING (order_id)
    GROUP BY i.categoria
)
SELECT
    RANK() OVER (ORDER BY receita DESC)                          AS posicao,
    categoria,
    pedidos,
    itens,
    ROUND(receita, 2)                                            AS receita,
    ROUND(receita / itens, 2)                                    AS preco_medio,
    ROUND(100 * receita / SUM(receita) OVER (), 1)               AS participacao_pct,
    -- soma acumulada da participação, da maior para a menor categoria
    ROUND(100 * SUM(receita) OVER (ORDER BY receita DESC)
              / SUM(receita) OVER (), 1)                         AS participacao_acumulada_pct
FROM por_categoria
ORDER BY posicao;
