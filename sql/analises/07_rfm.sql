-- Pergunta 6: segmentação RFM (recência, frequência e valor) dos clientes.
-- As notas e as regras de cada segmento estão na view segmentos_rfm (sql/modelo.sql).
SELECT
    segmento,
    COUNT(*)                                             AS clientes,
    ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)     AS clientes_pct,
    ROUND(SUM(valor), 2)                                 AS receita,
    ROUND(100 * SUM(valor) / SUM(SUM(valor)) OVER (), 1) AS receita_pct,
    ROUND(AVG(recencia_dias))                            AS recencia_media_dias,
    ROUND(AVG(valor), 2)                                 AS valor_medio
FROM segmentos_rfm
GROUP BY segmento
ORDER BY segmento;
