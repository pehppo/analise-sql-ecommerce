-- Pergunta 4: quanto o atraso derruba a nota que o cliente dá?
WITH pedidos_com_nota AS (
    SELECT
        CASE
            WHEN pe.dias_atraso <= 0  THEN '1. No prazo'
            WHEN pe.dias_atraso <= 3  THEN '2. 1 a 3 dias'
            WHEN pe.dias_atraso <= 7  THEN '3. 4 a 7 dias'
            WHEN pe.dias_atraso <= 14 THEN '4. 8 a 14 dias'
            ELSE                           '5. Mais de 14 dias'
        END AS faixa_atraso,
        a.nota
    FROM pedidos_entregues AS pe
    JOIN avaliacoes AS a USING (order_id)
)
SELECT
    faixa_atraso,
    COUNT(*)                                                AS pedidos,
    ROUND(AVG(nota), 2)                                     AS nota_media,
    ROUND(100 * AVG(CAST(nota = 1 AS INTEGER)), 1)          AS nota_1_pct,
    ROUND(100 * AVG(CAST(nota = 5 AS INTEGER)), 1)          AS nota_5_pct
FROM pedidos_com_nota
GROUP BY faixa_atraso
ORDER BY faixa_atraso;
