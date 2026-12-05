-- Recomendação 1: quanto melhoraria a satisfação se os estados que mais atrasam
-- chegassem à taxa de atraso média do país?
--
-- Premissa: um pedido que deixa de atrasar passa a ter a mesma chance de nota 1
-- (e a mesma nota média) de um pedido entregue no prazo.
WITH taxas AS (
    SELECT
        AVG(CAST(pe.entregue_com_atraso AS INTEGER))                                AS taxa_atraso_nacional,
        AVG(CAST(a.nota = 1 AS INTEGER)) FILTER (WHERE pe.entregue_com_atraso)      AS nota_1_atrasado,
        AVG(CAST(a.nota = 1 AS INTEGER)) FILTER (WHERE NOT pe.entregue_com_atraso)  AS nota_1_no_prazo,
        AVG(a.nota) FILTER (WHERE pe.entregue_com_atraso)                           AS nota_media_atrasado,
        AVG(a.nota) FILTER (WHERE NOT pe.entregue_com_atraso)                       AS nota_media_no_prazo,
        COUNT(a.nota)                                                               AS pedidos_avaliados
    FROM pedidos_entregues AS pe
    LEFT JOIN avaliacoes AS a USING (order_id)
),
por_estado AS (
    SELECT
        customer_state                              AS estado,
        COUNT(*)                                    AS pedidos,
        COUNT(*) FILTER (WHERE entregue_com_atraso) AS atrasados
    FROM pedidos_entregues
    GROUP BY customer_state
),
cenario AS (
    SELECT
        e.estado,
        e.pedidos,
        e.atrasados,
        -- só os estados acima da média entram no cenário
        e.atrasados - e.pedidos * t.taxa_atraso_nacional AS atrasos_evitados,
        t.*
    FROM por_estado AS e
    CROSS JOIN taxas AS t
    WHERE e.atrasados > e.pedidos * t.taxa_atraso_nacional
)
SELECT
    -- ROLLUP acrescenta uma linha de total, em que estado vem nulo
    COALESCE(estado, 'Total')                                                 AS estado,
    CAST(SUM(pedidos) AS INTEGER)                                             AS pedidos,
    CAST(SUM(atrasados) AS INTEGER)                                           AS atrasados_hoje,
    CAST(ROUND(SUM(atrasos_evitados)) AS INTEGER)                             AS atrasos_evitados,
    CAST(ROUND(SUM(atrasos_evitados) * ANY_VALUE(nota_1_atrasado - nota_1_no_prazo)) AS INTEGER)
                                                                              AS notas_1_evitadas,
    -- quanto a nota média do país inteiro subiria
    ROUND(SUM(atrasos_evitados) * ANY_VALUE(nota_media_no_prazo - nota_media_atrasado)
          / ANY_VALUE(pedidos_avaliados), 3)                                  AS ganho_nota_media_nacional
FROM cenario
GROUP BY ROLLUP (estado)
ORDER BY estado IS NULL, atrasos_evitados DESC;
