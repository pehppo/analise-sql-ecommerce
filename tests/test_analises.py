"""Testes de consistência dos resultados das análises (sql/analises/)."""

import pandas as pd


def test_participacao_das_categorias_soma_100(executar_analise):
    categorias = executar_analise("02_categorias")
    assert abs(categorias["participacao_pct"].sum() - 100) < 1
    assert categorias["participacao_acumulada_pct"].iloc[-1] == 100


def test_faixas_de_atraso_cobrem_todos_os_pedidos_avaliados(executar_analise, conexao):
    faixas = executar_analise("04_atraso_vs_avaliacao")
    avaliados = conexao.execute(
        "SELECT COUNT(*) FROM pedidos_entregues JOIN avaliacoes USING (order_id)"
    ).fetchone()[0]
    assert faixas["pedidos"].sum() == avaliados


def test_retencao_das_coortes_entre_0_e_100(executar_analise):
    coortes = executar_analise("06_coortes")
    assert coortes["retencao_pct"].between(0, 100).all()
    assert (coortes["clientes_ativos"] <= coortes["clientes"]).all()


def test_segmentos_rfm_somam_todos_os_clientes(executar_analise):
    segmentos = executar_analise("07_rfm")
    assert abs(segmentos["clientes_pct"].sum() - 100) < 1
    assert abs(segmentos["receita_pct"].sum() - 100) < 1


def test_rfm_da_o_mesmo_resultado_em_toda_execucao(executar_analise):
    # Uma versão anterior com NTILE dividia empates ao acaso e mudava a cada execução.
    primeira = executar_analise("07_rfm")
    for _ in range(3):
        pd.testing.assert_frame_equal(executar_analise("07_rfm"), primeira)


def test_curva_de_pareto_e_crescente(executar_analise):
    pareto = executar_analise("09_vendedores_pareto")
    assert pareto["receita_acumulada_pct"].is_monotonic_increasing
    assert pareto["receita_acumulada_pct"].max() <= 100


def test_cenario_de_atraso_soma_os_estados(executar_analise):
    cenario = executar_analise("10_impacto_atraso")
    estados = cenario[cenario["estado"] != "Total"]
    total = cenario[cenario["estado"] == "Total"].iloc[0]
    assert estados["atrasos_evitados"].sum() - total["atrasos_evitados"] <= len(estados)
    assert (estados["atrasos_evitados"] <= estados["atrasados_hoje"]).all()
