"""Testes de qualidade da camada de modelo (sql/modelo.sql).

Cada teste confere uma premissa que as análises assumem. Se algum falhar,
os números do README deixam de ser confiáveis.
"""

import pytest


def contar(conexao, consulta: str) -> int:
    return conexao.execute(consulta).fetchone()[0]


@pytest.mark.parametrize(
    ("view", "chave"),
    [
        ("pedidos", "order_id"),
        ("pedidos_entregues", "order_id"),
        ("valor_pedidos", "order_id"),
        ("avaliacoes", "order_id"),
        ("segmentos_rfm", "customer_unique_id"),
    ],
)
def test_views_sem_chave_duplicada(conexao, view, chave):
    duplicadas = contar(
        conexao, f"SELECT COUNT(*) - COUNT(DISTINCT {chave}) FROM {view}"
    )
    assert duplicadas == 0, f"{view} tem {duplicadas} valores repetidos de {chave}"


def test_joins_nao_perdem_nem_duplicam_linhas(conexao):
    # pedidos junta orders com customers; itens junta order_items com products
    assert contar(conexao, "SELECT COUNT(*) FROM pedidos") == contar(
        conexao, "SELECT COUNT(*) FROM orders"
    )
    assert contar(conexao, "SELECT COUNT(*) FROM itens") == contar(
        conexao, "SELECT COUNT(*) FROM order_items"
    )


def test_pedidos_entregues_respeitam_os_filtros(conexao):
    fora_do_filtro = contar(
        conexao,
        """
        SELECT COUNT(*) FROM pedidos_entregues
        WHERE order_status <> 'delivered'
           OR order_delivered_customer_date IS NULL
           OR mes_compra NOT BETWEEN DATE '2017-01-01' AND DATE '2018-08-01'
        """,
    )
    assert fora_do_filtro == 0


def test_receita_bate_com_os_itens(conexao):
    # A receita agregada por pedido precisa ser igual à soma direta dos itens entregues:
    # se um join duplicasse linhas, valor_pedidos ficaria maior.
    diferenca = contar(
        conexao,
        """
        SELECT ABS(
            (SELECT SUM(valor_total) FROM valor_pedidos)
          - (SELECT SUM(i.price + i.freight_value)
             FROM order_items AS i
             WHERE i.order_id IN (SELECT order_id FROM pedidos_entregues))
        )
        """,
    )
    assert diferenca < 0.01


def test_notas_dentro_da_escala(conexao):
    assert (
        contar(
            conexao, "SELECT COUNT(*) FROM avaliacoes WHERE nota NOT BETWEEN 1 AND 5"
        )
        == 0
    )
    assert (
        contar(
            conexao,
            "SELECT COUNT(*) FROM segmentos_rfm "
            "WHERE nota_r NOT BETWEEN 1 AND 5 OR nota_v NOT BETWEEN 1 AND 5",
        )
        == 0
    )


def test_todo_cliente_com_compra_tem_segmento(conexao):
    clientes = contar(
        conexao, "SELECT COUNT(DISTINCT customer_unique_id) FROM valor_pedidos"
    )
    segmentados = contar(
        conexao, "SELECT COUNT(*) FROM segmentos_rfm WHERE segmento IS NOT NULL"
    )
    assert segmentados == clientes
