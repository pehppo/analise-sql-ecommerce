-- Pergunta 3: o prazo prometido é cumprido? Onde a entrega mais atrasa?
SELECT
    customer_state                                              AS estado,
    COUNT(*)                                                    AS pedidos,
    ROUND(AVG(dias_ate_entrega), 1)                             AS media_dias_entrega,
    ROUND(100 * AVG(CAST(entregue_com_atraso AS INTEGER)), 1)   AS atrasados_pct,
    -- FILTER aplica a média só aos pedidos atrasados
    ROUND(AVG(dias_atraso) FILTER (WHERE entregue_com_atraso), 1) AS media_dias_atraso_quando_atrasa
FROM pedidos_entregues
GROUP BY customer_state
ORDER BY atrasados_pct DESC;
