-- Recomendação 2: quanto renderia trazer de volta parte dos clientes de alto valor?
--   * "Alto valor em risco": campanha de reativação.
--   * "Novos de alto valor": incentivo à segunda compra.
--
-- Premissa: cada cliente que volta faz um pedido com o ticket médio do próprio segmento.
-- As taxas de retorno simuladas partem da taxa de recompra atual da base (3%).
WITH segmentos AS (
    SELECT
        segmento,
        COUNT(*)                     AS clientes,
        SUM(valor) / SUM(frequencia) AS ticket_medio
    FROM segmentos_rfm
    WHERE segmento IN ('3. Novos de alto valor', '5. Alto valor em risco')
    GROUP BY segmento
),
receita_mensal AS (
    SELECT SUM(valor_total) / COUNT(DISTINCT mes_compra) AS receita_media_mensal
    FROM valor_pedidos
)
SELECT
    s.segmento,
    s.clientes,
    ROUND(s.ticket_medio, 2)                                      AS ticket_medio,
    c.taxa_retorno_pct,
    CAST(ROUND(s.clientes * c.taxa_retorno_pct / 100) AS INTEGER) AS clientes_que_voltam,
    ROUND(s.clientes * c.taxa_retorno_pct / 100 * s.ticket_medio, 2) AS receita_adicional,
    -- para comparar: quanto essa receita representa de um mês médio
    ROUND(100 * s.clientes * c.taxa_retorno_pct / 100 * s.ticket_medio
              / r.receita_media_mensal, 1)                        AS pct_receita_mensal
FROM segmentos AS s
CROSS JOIN receita_mensal AS r
CROSS JOIN (VALUES (3), (5), (10)) AS c(taxa_retorno_pct)
ORDER BY s.segmento, c.taxa_retorno_pct;
