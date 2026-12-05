-- Pergunta 1: como evoluíram pedidos, receita e ticket médio mês a mês?
-- Receita = produtos + frete dos pedidos entregues.
WITH por_mes AS (
    SELECT
        mes_compra,
        COUNT(*)          AS pedidos,
        SUM(valor_total)  AS receita
    FROM valor_pedidos
    GROUP BY mes_compra
)
SELECT
    mes_compra,
    pedidos,
    ROUND(receita, 2)                                   AS receita,
    ROUND(receita / pedidos, 2)                         AS ticket_medio,
    -- LAG busca o valor da linha anterior na ordem dos meses
    ROUND(100 * (receita / LAG(receita) OVER (ORDER BY mes_compra) - 1), 1)
                                                        AS crescimento_mes_pct,
    -- 12 linhas atrás = mesmo mês do ano anterior (só existe para 2018)
    ROUND(100 * (receita / LAG(receita, 12) OVER (ORDER BY mes_compra) - 1), 1)
                                                        AS crescimento_ano_pct
FROM por_mes
ORDER BY mes_compra;
