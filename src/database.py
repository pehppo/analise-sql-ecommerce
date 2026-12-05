"""Cria o banco DuckDB a partir dos CSVs do Olist e aplica a camada de modelo."""

from pathlib import Path

import duckdb

from src.config import CAMINHO_BANCO, PASTA_DADOS, PASTA_SQL, TABELAS


def verificar_arquivos() -> None:
    """Para com uma mensagem clara se algum CSV estiver faltando."""
    faltando = [
        arquivo for arquivo in TABELAS.values() if not (PASTA_DADOS / arquivo).exists()
    ]
    if faltando:
        raise FileNotFoundError(
            f"Arquivos não encontrados em {PASTA_DADOS}: {', '.join(faltando)}. "
            "Baixe o dataset do Kaggle (veja data/README.md)."
        )


def criar_banco(caminho_banco: Path | str = CAMINHO_BANCO) -> duckdb.DuckDBPyConnection:
    """Carrega cada CSV numa tabela e cria as views de sql/modelo.sql.

    Use caminho_banco=":memory:" para um banco temporário (os testes fazem isso).
    """
    verificar_arquivos()
    conexao = duckdb.connect(str(caminho_banco))

    for tabela, arquivo in TABELAS.items():
        caminho = (PASTA_DADOS / arquivo).as_posix()
        conexao.execute(
            f"CREATE OR REPLACE TABLE {tabela} AS SELECT * FROM read_csv('{caminho}')"
        )
        linhas = conexao.execute(f"SELECT COUNT(*) FROM {tabela}").fetchone()[0]
        print(f"  {tabela:<22} {linhas:>9,} linhas".replace(",", "."))

    conexao.execute((PASTA_SQL / "modelo.sql").read_text(encoding="utf-8"))
    return conexao
