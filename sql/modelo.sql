-- Camada de modelo: views limpas sobre as tabelas brutas do Olist.
-- As análises em sql/analises/ leem só destas views.
--
-- Decisões de limpeza (ver README):
--   * Período de análise: jan/2017 a ago/2018. 2016 tem poucos pedidos e um mês sem
--     dados, e set-out/2018 têm só 20 pedidos (a base foi extraída no meio do mês).
--   * Receita e logística usam só pedidos entregues.
--   * O cliente é o customer_unique_id: o customer_id muda a cada pedido.

-- Um registro por pedido, com o cliente e as métricas de entrega.
CREATE OR REPLACE VIEW pedidos AS
SELECT
    o.order_id,
    o.order_status,
    c.customer_unique_id,
    c.customer_state,
    o.order_purchase_timestamp,
    CAST(date_trunc('month', o.order_purchase_timestamp) AS DATE) AS mes_compra,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    date_diff('day', o.order_purchase_timestamp, o.order_delivered_customer_date) AS dias_ate_entrega,
    -- positivo = chegou depois do prazo prometido; negativo = chegou antes
    date_diff('day', CAST(o.order_estimated_delivery_date AS DATE),
                     CAST(o.order_delivered_customer_date AS DATE)) AS dias_atraso
FROM orders AS o
JOIN customers AS c USING (customer_id);

-- Pedidos entregues dentro do período de análise: a base das análises.
CREATE OR REPLACE VIEW pedidos_entregues AS
SELECT
    *,
    dias_atraso > 0 AS entregue_com_atraso
FROM pedidos
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND mes_compra BETWEEN DATE '2017-01-01' AND DATE '2018-08-01';

-- Um registro por item vendido, com a categoria do produto.
-- 610 produtos não têm categoria: ficam como 'sem_categoria'.
CREATE OR REPLACE VIEW itens AS
SELECT
    i.order_id,
    i.order_item_id,
    i.product_id,
    i.seller_id,
    COALESCE(p.product_category_name, 'sem_categoria') AS categoria,
    i.price AS preco,
    i.freight_value AS frete
FROM order_items AS i
LEFT JOIN products AS p USING (product_id);

-- Valor de cada pedido entregue: produtos + frete, somados por pedido.
-- Agregar ANTES de juntar com outras tabelas evita duplicar valores
-- (um pedido pode ter vários itens e vários pagamentos).
CREATE OR REPLACE VIEW valor_pedidos AS
SELECT
    pe.order_id,
    pe.customer_unique_id,
    pe.mes_compra,
    SUM(i.preco) AS valor_produtos,
    SUM(i.frete) AS valor_frete,
    SUM(i.preco + i.frete) AS valor_total
FROM pedidos_entregues AS pe
JOIN itens AS i USING (order_id)
GROUP BY ALL;

-- Uma avaliação por pedido. 547 pedidos têm mais de uma: fica a respondida por último.
CREATE OR REPLACE VIEW avaliacoes AS
SELECT order_id, review_score AS nota
FROM order_reviews
QUALIFY row_number() OVER (
    PARTITION BY order_id
    ORDER BY review_answer_timestamp DESC, review_creation_date DESC, review_id
) = 1;

-- Segmentação RFM: um registro por cliente, com recência, frequência, valor e segmento.
-- Fica no modelo porque é usada por mais de uma análise (07 e 11).
-- Data de referência: o dia seguinte à última compra do período.
CREATE OR REPLACE VIEW segmentos_rfm AS
WITH referencia AS (
    SELECT CAST(MAX(order_purchase_timestamp) AS DATE) + 1 AS data_ref
    FROM pedidos_entregues
),
por_cliente AS (
    SELECT
        vp.customer_unique_id,
        date_diff('day', CAST(MAX(pe.order_purchase_timestamp) AS DATE), r.data_ref) AS recencia_dias,
        COUNT(*)            AS frequencia,
        SUM(vp.valor_total) AS valor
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
)
SELECT
    *,
    -- 97% dos clientes compram uma vez só, então a frequência não cabe em 5 grupos:
    -- ela entra como "comprou mais de uma vez ou não".
    CASE
        WHEN frequencia >= 2 AND nota_r >= 4 THEN '1. Fiéis ativos'
        WHEN frequencia >= 2                 THEN '2. Fiéis sumidos'
        WHEN nota_r >= 4 AND nota_v >= 4     THEN '3. Novos de alto valor'
        WHEN nota_r >= 4                     THEN '4. Novos'
        WHEN nota_r <= 2 AND nota_v >= 4     THEN '5. Alto valor em risco'
        ELSE                                      '6. Inativos'
    END AS segmento
FROM notas;
