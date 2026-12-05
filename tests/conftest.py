import duckdb
import pandas as pd
import pytest

from src.config import PASTA_DADOS, PASTA_SQL, TABELAS
from src.database import criar_banco


@pytest.fixture(scope="session")
def conexao() -> duckdb.DuckDBPyConnection:
    """Banco em memória, criado uma vez para todos os testes."""
    if not all((PASTA_DADOS / arquivo).exists() for arquivo in TABELAS.values()):
        pytest.skip(
            "Dados do Kaggle não encontrados em data/raw/ (veja data/README.md)."
        )
    banco = criar_banco(":memory:")
    yield banco
    banco.close()


@pytest.fixture(scope="session")
def executar_analise(conexao):
    """Roda uma consulta de sql/analises/ pelo nome do arquivo, sem a extensão."""

    def executar(nome: str) -> pd.DataFrame:
        consulta = (PASTA_SQL / "analises" / f"{nome}.sql").read_text(encoding="utf-8")
        return conexao.execute(consulta).df()

    return executar
