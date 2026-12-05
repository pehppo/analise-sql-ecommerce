"""Roda cada consulta de sql/analises/ e salva o resultado em CSV."""

import duckdb
import pandas as pd

from src.config import PASTA_RESULTADOS, PASTA_SQL


def executar_analises(conexao: duckdb.DuckDBPyConnection) -> dict[str, pd.DataFrame]:
    """Executa as consultas em ordem e devolve os resultados pelo nome do arquivo."""
    PASTA_RESULTADOS.mkdir(exist_ok=True)
    resultados = {}

    for arquivo_sql in sorted((PASTA_SQL / "analises").glob("*.sql")):
        nome = arquivo_sql.stem
        tabela = conexao.execute(arquivo_sql.read_text(encoding="utf-8")).df()
        tabela.to_csv(
            PASTA_RESULTADOS / f"{nome}.csv", index=False, lineterminator="\n"
        )
        resultados[nome] = tabela
        print(f"  {nome:<26} {len(tabela):>4} linhas")

    return resultados
