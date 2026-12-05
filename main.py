"""Roda o projeto inteiro: cria o banco, executa as análises e gera os gráficos."""

from src.analyses import executar_analises
from src.charts import gerar_graficos
from src.database import criar_banco


def main() -> None:
    print("Criando o banco DuckDB...")
    conexao = criar_banco()

    print("\nExecutando as análises...")
    resultados = executar_analises(conexao)

    print("\nGerando os gráficos...")
    gerar_graficos(resultados)

    conexao.close()
    print("\nPronto. Resultados em resultados/")


if __name__ == "__main__":
    main()
