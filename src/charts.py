"""Gera os gráficos do README a partir dos resultados das análises."""

import matplotlib

matplotlib.use("Agg")  # gera arquivos sem abrir janela

import matplotlib.pyplot as plt
import pandas as pd
from matplotlib.ticker import FuncFormatter

from src.config import PASTA_GRAFICOS

AZUL = "#257de0"
LARANJA = "#f47230"
TEXTO = "#191919"
TEXTO_SECUNDARIO = "#666666"
GRADE = "#e7e7e7"
EIXO = "#c2c2c2"
MESES = [
    "jan",
    "fev",
    "mar",
    "abr",
    "mai",
    "jun",
    "jul",
    "ago",
    "set",
    "out",
    "nov",
    "dez",
]


def formatar_numero(valor: float, casas: int = 0) -> str:
    """Formata no padrão brasileiro: 1.234,5."""
    texto = f"{valor:,.{casas}f}"
    return texto.replace(",", "X").replace(".", ",").replace("X", ".")


def configurar_estilo() -> None:
    plt.rcParams.update(
        {
            "figure.facecolor": "white",
            "axes.facecolor": "white",
            "axes.edgecolor": EIXO,
            "axes.labelcolor": TEXTO_SECUNDARIO,
            "axes.titlecolor": TEXTO,
            "axes.titlesize": 13,
            "axes.titleweight": "bold",
            "axes.titlelocation": "left",
            "axes.titlepad": 14,
            "axes.spines.top": False,
            "axes.spines.right": False,
            "axes.grid": True,
            "grid.color": GRADE,
            "grid.linewidth": 0.8,
            "axes.axisbelow": True,
            "xtick.color": TEXTO_SECUNDARIO,
            "ytick.color": TEXTO_SECUNDARIO,
            "font.size": 10,
            "legend.frameon": False,
        }
    )


EIXO_BR = FuncFormatter(lambda valor, _: formatar_numero(valor))


def salvar(figura: plt.Figure, nome: str) -> None:
    figura.tight_layout()
    figura.savefig(PASTA_GRAFICOS / f"{nome}.png", dpi=150)
    plt.close(figura)
    print(f"  {nome}.png")


def grafico_receita_mensal(dados: pd.DataFrame) -> None:
    meses = pd.to_datetime(dados["mes_compra"])
    rotulos = [
        f"{MESES[m.month - 1]}\n{m.year}" if m.month == 1 else MESES[m.month - 1]
        for m in meses
    ]
    receita_mil = dados["receita"] / 1000

    figura, eixo = plt.subplots(figsize=(10, 4.5))
    eixo.bar(range(len(dados)), receita_mil, color=AZUL, width=0.7)
    eixo.set_xticks(range(len(dados)), rotulos)
    eixo.grid(axis="x", visible=False)
    eixo.set_ylabel("Receita (R$ mil)")
    eixo.yaxis.set_major_formatter(EIXO_BR)
    eixo.set_title("Receita mensal dos pedidos entregues")

    pico = int(receita_mil.idxmax())
    eixo.annotate(
        f"Black Friday\nR$ {formatar_numero(receita_mil[pico])} mil",
        xy=(pico, receita_mil[pico]),
        xytext=(0, 6),
        textcoords="offset points",
        ha="center",
        va="bottom",
        fontsize=9,
        color=TEXTO,
    )
    eixo.set_ylim(0, receita_mil.max() * 1.18)
    salvar(figura, "01_receita_mensal")


def grafico_categorias(dados: pd.DataFrame) -> None:
    top = dados.head(10).iloc[::-1]
    nomes = top["categoria"].str.replace("_", " ").str.capitalize()

    figura, eixo = plt.subplots(figsize=(9, 5))
    eixo.barh(nomes, top["receita"] / 1000, color=AZUL, height=0.6)
    eixo.grid(axis="y", visible=False)
    eixo.set_xlabel("Receita de produtos (R$ mil)")
    eixo.xaxis.set_major_formatter(EIXO_BR)
    eixo.set_title("10 categorias com maior receita")
    for posicao, (valor, participacao) in enumerate(
        zip(top["receita"] / 1000, top["participacao_pct"])
    ):
        eixo.text(
            valor + 12,
            posicao,
            f"{formatar_numero(participacao, 1)}%",
            va="center",
            fontsize=9,
            color=TEXTO_SECUNDARIO,
        )
    eixo.set_xlim(0, top["receita"].max() / 1000 * 1.12)
    salvar(figura, "02_categorias")


def grafico_atraso_por_estado(dados: pd.DataFrame) -> None:
    # Estados com menos de 100 pedidos (RR, AP, AC) ficam de fora: amostra pequena demais.
    estados = dados[dados["pedidos"] >= 100].sort_values("atrasados_pct")

    figura, eixo = plt.subplots(figsize=(8, 7))
    eixo.barh(estados["estado"], estados["atrasados_pct"], color=AZUL, height=0.6)
    eixo.grid(axis="y", visible=False)
    eixo.set_xlabel("Pedidos entregues com atraso (%)")
    eixo.set_title("Atraso na entrega por estado do cliente")
    for posicao, valor in enumerate(estados["atrasados_pct"]):
        eixo.text(
            valor + 0.3,
            posicao,
            formatar_numero(valor, 1),
            va="center",
            fontsize=8,
            color=TEXTO_SECUNDARIO,
        )
    salvar(figura, "03_atraso_por_estado")


def grafico_atraso_vs_avaliacao(dados: pd.DataFrame) -> None:
    faixas = dados["faixa_atraso"].str.split(". ", n=1).str[1]

    figura, eixo = plt.subplots(figsize=(8, 4.5))
    eixo.bar(faixas, dados["nota_media"], color=AZUL, width=0.6)
    eixo.grid(axis="x", visible=False)
    eixo.set_ylim(0, 5)
    eixo.set_ylabel("Nota média (1 a 5)")
    eixo.set_xlabel("Atraso em relação ao prazo prometido")
    eixo.set_title("Nota da avaliação conforme o atraso")
    for posicao, valor in enumerate(dados["nota_media"]):
        eixo.text(
            posicao,
            valor + 0.08,
            formatar_numero(valor, 2),
            ha="center",
            fontsize=9,
            color=TEXTO,
        )
    salvar(figura, "04_atraso_vs_avaliacao")


def grafico_rfm(dados: pd.DataFrame) -> None:
    segmentos = dados["segmento"].str.split(". ", n=1).str[1]
    posicoes = range(len(dados))
    largura = 0.38

    figura, eixo = plt.subplots(figsize=(9, 4.8))
    eixo.bar(
        [p - largura / 2 for p in posicoes],
        dados["clientes_pct"],
        largura,
        color=AZUL,
        label="% dos clientes",
    )
    eixo.bar(
        [p + largura / 2 for p in posicoes],
        dados["receita_pct"],
        largura,
        color=LARANJA,
        label="% da receita",
    )
    eixo.set_xticks(list(posicoes), segmentos.str.replace(" ", "\n", n=1))
    eixo.grid(axis="x", visible=False)
    eixo.set_ylabel("%")
    eixo.set_title("Segmentos RFM: clientes x receita")
    eixo.legend(loc="upper left")
    salvar(figura, "07_rfm")


def grafico_pareto_vendedores(dados: pd.DataFrame) -> None:
    rotulos = [f"Top {p}%" for p in dados["top_vendedores_pct"]]

    figura, eixo = plt.subplots(figsize=(8, 4.5))
    eixo.bar(rotulos, dados["receita_acumulada_pct"], color=AZUL, width=0.6)
    eixo.grid(axis="x", visible=False)
    eixo.set_ylim(0, 105)
    eixo.set_ylabel("Receita acumulada (%)")
    eixo.set_title("Concentração da receita nos maiores vendedores")
    for posicao, (valor, vendedores) in enumerate(
        zip(dados["receita_acumulada_pct"], dados["vendedores"])
    ):
        eixo.text(
            posicao,
            valor + 1.5,
            f"{formatar_numero(valor, 1)}%",
            ha="center",
            fontsize=9,
            color=TEXTO,
        )
        eixo.text(
            posicao,
            3,
            f"{formatar_numero(vendedores)}\nvendedores",
            ha="center",
            fontsize=8,
            color="white",
        )
    salvar(figura, "09_vendedores_pareto")


def gerar_graficos(resultados: dict[str, pd.DataFrame]) -> None:
    PASTA_GRAFICOS.mkdir(parents=True, exist_ok=True)
    configurar_estilo()
    grafico_receita_mensal(resultados["01_receita_mensal"])
    grafico_categorias(resultados["02_categorias"])
    grafico_atraso_por_estado(resultados["03_entregas_por_estado"])
    grafico_atraso_vs_avaliacao(resultados["04_atraso_vs_avaliacao"])
    grafico_rfm(resultados["07_rfm"])
    grafico_pareto_vendedores(resultados["09_vendedores_pareto"])
