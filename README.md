# Análise SQL de E-commerce: KPIs da Olist

Análise de cerca de 100 mil pedidos reais de um marketplace brasileiro, feita em **SQL (DuckDB)**, para responder perguntas de negócio sobre receita, categorias, logística, satisfação, recompra, clientes, pagamentos e vendedores.

![Python](https://img.shields.io/badge/Python-3.11+-3776AB?logo=python&logoColor=white)
![DuckDB](https://img.shields.io/badge/DuckDB-SQL-FFF000?logo=duckdb&logoColor=black)
![pandas](https://img.shields.io/badge/pandas-150458?logo=pandas&logoColor=white)

## Principais conclusões

Período analisado: **jan/2017 a ago/2018**, com 96.203 pedidos entregues, R$ 15,4 milhões em receita e 93.096 clientes.

- **O crescimento parou em 2018.** A receita subiu de forma contínua ao longo de 2017 e teve o pico na Black Friday (R$ 1,15 milhão em novembro, +53,5% sobre outubro). Desde janeiro de 2018, porém, ficou estável entre R$ 0,97 e 1,13 milhão por mês.
- **O atraso derruba a avaliação.** Pedidos no prazo recebem nota média de 4,29. Com 4 a 7 dias de atraso, a média cai para 2,10, e 58,6% dos clientes dão nota 1.
- **O prazo prometido é folgado.** A Olist promete em média 24,3 dias e entrega em 12,5, então só 6,8% dos pedidos atrasam. No Nordeste, porém, o atraso chega a 21,5% (AL) e 17,5% (MA), contra 4,5% em SP.
- **Quase ninguém volta a comprar.** Só 3,0% dos clientes fizeram mais de um pedido, e a retenção mensal de cada coorte fica abaixo de 1%. Isso é crescimento à base de aquisição, não de fidelização.
- **Há receita em risco.** Clientes de alto valor sem comprar há 269 dias ou mais (392 em média) são 14,7% da base e responderam por 27,4% da receita. São o público natural de uma campanha de reativação.
- **A receita se concentra em poucos vendedores.** Os 20% maiores vendedores (589) fazem 82,2% da receita, e só os 30 maiores fazem 25,9%.

## Recomendações

As conclusões viram duas ações, cada uma com o impacto estimado por uma consulta própria.

### 1. Atacar o atraso onde há volume, começando pelo RJ
[`10_impacto_atraso.sql`](sql/analises/10_impacto_atraso.sql)

Se os 16 estados com atraso acima da média nacional (6,8%) chegassem a essa média, cerca de **1.400 pedidos deixariam de atrasar** e **660 avaliações nota 1 seriam evitadas** no período.

| Estado | Pedidos | Atrasados hoje | Atrasos evitados | Notas 1 evitadas |
|---|---:|---:|---:|---:|
| RJ | 12.310 | 1.495 | 659 | 311 |
| BA | 3.253 | 396 | 175 | 83 |
| CE | 1.273 | 176 | 90 | 42 |
| ES | 1.992 | 214 | 79 | 37 |
| MA | 713 | 125 | 77 | 36 |
| Outros 11 estados | 9.270 | 950 | 320 | 151 |
| **Total** | **28.811** | **3.356** | **1.400** | **660** |

O ranking muda quando se olha volume em vez de taxa. Alagoas tem o pior percentual de atraso (21,5%), mas só 58 atrasos evitáveis. **O RJ sozinho responde por 47% do ganho**: tem uma taxa de 12,1% sobre o segundo maior volume de pedidos do país. É por ele que um projeto de logística deveria começar.

O efeito na nota média do país é pequeno (+0,03), porque 93% dos pedidos já chegam no prazo. O ganho está em reduzir as notas 1, que se concentram nos pedidos atrasados.

Premissa: um pedido que deixa de atrasar passa a ter a mesma chance de nota 1 de um pedido entregue no prazo (6,6%, contra 53,8% nos atrasados).

### 2. Campanhas para os clientes de alto valor
[`11_impacto_reativacao.sql`](sql/analises/11_impacto_reativacao.sql)

Com 3% de recompra, cada cliente de alto valor que volta faz diferença. A consulta simula duas campanhas: segunda compra para os *novos de alto valor* e reativação para os de *alto valor em risco*.

| Segmento | Clientes | Ticket médio | Se 3% voltarem | Se 5% voltarem | Se 10% voltarem |
|---|---:|---:|---:|---:|---:|
| Novos de alto valor | 14.410 | R$ 301,97 | R$ 130,5 mil | R$ 217,6 mil | R$ 435,1 mil |
| Alto valor em risco | 13.699 | R$ 307,46 | R$ 126,4 mil | R$ 210,6 mil | R$ 421,2 mil |

No cenário mais conservador (3%, igual à taxa de recompra atual), cada campanha traria cerca de R$ 130 mil, o equivalente a 16% a 17% de um mês médio de receita. É receita bruta: o custo da campanha, como cupons e mídia, sai desse valor.

Premissa: cada cliente que volta faz um pedido com o ticket médio do próprio segmento.

## Perguntas e resultados

Cada pergunta tem uma consulta em [`sql/analises/`](sql/analises/) e o resultado completo em CSV em [`resultados/`](resultados/).

### 1. Como evoluíram pedidos, receita e ticket médio?
[`01_receita_mensal.sql`](sql/analises/01_receita_mensal.sql): crescimento mês a mês e ano a ano com `LAG`.

![Receita mensal](resultados/graficos/01_receita_mensal.png)

Agosto de 2018 faturou 52,6% mais que agosto de 2017, mas esse crescimento veio todo de 2017. O ticket médio ficou entre R$ 146 e R$ 170 o período inteiro: a receita acompanhou o número de pedidos, não o valor de cada um.

### 2. Quais categorias concentram a receita?
[`02_categorias.sql`](sql/analises/02_categorias.sql): ranking, participação e participação acumulada com window functions.

![Categorias](resultados/graficos/02_categorias.png)

Nenhuma categoria passa de 10% da receita: as 5 maiores somam 39,9%, e são precisas 18 das 74 para chegar a 81%. *Relógios e presentes* fatura quase tanto quanto *beleza e saúde* com 36% menos pedidos, por ter preço médio maior (R$ 199 contra R$ 131).

### 3. O prazo de entrega é cumprido? Onde mais atrasa?
[`03_entregas_por_estado.sql`](sql/analises/03_entregas_por_estado.sql): `AVG ... FILTER (WHERE ...)` para a média só dos atrasados.

![Atraso por estado](resultados/graficos/03_atraso_por_estado.png)

O atraso se concentra no Nordeste e no Norte, onde a entrega também é mais longa (24,5 dias em média em AL, contra 8,7 em SP). O RJ é a exceção do Sudeste: 12,1% de atraso em mais de 12 mil pedidos. O gráfico deixa de fora os estados com menos de 100 pedidos (RR, AP e AC).

### 4. Quanto o atraso afeta a avaliação?
[`04_atraso_vs_avaliacao.sql`](sql/analises/04_atraso_vs_avaliacao.sql): faixas de atraso com `CASE` e taxas com `AVG` sobre booleanos.

![Atraso x avaliação](resultados/graficos/04_atraso_vs_avaliacao.png)

| Atraso | Pedidos | Nota média | Nota 1 | Nota 5 |
|---|---:|---:|---:|---:|
| No prazo | 89.182 | 4,29 | 6,6% | 62,3% |
| 1 a 3 dias | 1.851 | 3,29 | 25,1% | 33,2% |
| 4 a 7 dias | 1.748 | 2,10 | 58,6% | 14,1% |
| 8 a 14 dias | 1.446 | 1,67 | 70,6% | 6,8% |
| Mais de 14 dias | 1.333 | 1,72 | 68,9% | 7,2% |

O estrago acontece na primeira semana de atraso. Depois disso a nota já está no piso.

### 5. Os clientes voltam a comprar?
[`05_recompra.sql`](sql/analises/05_recompra.sql) e [`06_coortes.sql`](sql/analises/06_coortes.sql): `ROW_NUMBER` para numerar as compras de cada cliente e análise de coorte por mês da primeira compra.

Dos 93.096 clientes, 2.789 (3,0%) compraram mais de uma vez. Para quem volta, a mediana é de 29 dias até a segunda compra. Na análise de coorte, a fatia de clientes que volta a comprar em cada um dos 6 meses seguintes fica entre 0,1% e 0,7%, sem nenhuma coorte se destacando.

### 6. Como segmentar os clientes?
[`07_rfm.sql`](sql/analises/07_rfm.sql): segmentação RFM com notas de 1 a 5 por quintil (`CUME_DIST`) para recência e valor.

![Segmentos RFM](resultados/graficos/07_rfm.png)

Como 97% dos clientes compram uma vez só, a frequência não dá para dividir em 5 grupos. Ela entra como "comprou mais de uma vez ou não", e a recência e o valor definem o resto. Dois segmentos valem atenção: *novos de alto valor* (15,5% dos clientes, 28,3% da receita), para converter na segunda compra, e *alto valor em risco* (14,7%, 27,4%), para reativar. O impacto de campanhas para cada um está em [Recomendações](#2-campanhas-para-os-clientes-de-alto-valor).

As notas usam `CUME_DIST` em vez de `NTILE`: muitos clientes têm a mesma recência, e o `NTILE` divide esses empates ao acaso, então o resultado mudava a cada execução. Com `CUME_DIST`, clientes empatados recebem a mesma nota.

### 7. Como os clientes pagam?
[`08_pagamentos.sql`](sql/analises/08_pagamentos.sql)

| Meio | Pedidos | Valor médio | Parcelados | Parcelas (média) |
|---|---:|---:|---:|---:|
| Cartão de crédito | 77,0% | R$ 162,19 | 66,8% | 3,5 |
| Boleto | 19,9% | R$ 144,32 | — | — |
| Voucher | 3,8% | R$ 62,54 | — | — |
| Cartão de débito | 1,5% | R$ 140,14 | — | — |

O total passa de 100% porque um pedido pode combinar meios (cartão + voucher, por exemplo). Dois em cada três pagamentos no cartão são parcelados, mesmo com ticket médio de R$ 160.

### 8. A receita depende de poucos vendedores?
[`09_vendedores_pareto.sql`](sql/analises/09_vendedores_pareto.sql): curva de Pareto com soma acumulada e `JOIN` em uma tabela de faixas (`VALUES`).

![Pareto de vendedores](resultados/graficos/09_vendedores_pareto.png)

É um Pareto clássico: 20% dos 2.945 vendedores fazem 82% da receita. A saída dos maiores vendedores pesaria muito mais do que o número deles sugere.

## Dados e decisões de modelagem

Os dados são o [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce): 9 tabelas com pedidos, itens, pagamentos, avaliações, clientes, vendedores, produtos e geolocalização, de set/2016 a out/2018.

Antes das análises, [`sql/modelo.sql`](sql/modelo.sql) cria uma camada de views que trata as armadilhas da base:

- **Período:** só jan/2017 a ago/2018. 2016 tem poucos pedidos e um mês sem dados, e set-out/2018 têm 20 pedidos no total, porque a extração foi feita no meio do mês.
- **Cliente:** o `customer_id` muda a cada pedido. Quem identifica a pessoa é o `customer_unique_id`. Usar o campo errado faria a taxa de recompra parecer zero.
- **Valores:** um pedido pode ter vários itens e vários pagamentos. Os valores são somados por pedido *antes* dos joins, para não duplicar receita.
- **Avaliações:** 547 pedidos têm mais de uma avaliação. Fica a respondida por último (`QUALIFY ROW_NUMBER() ...`).
- **Receita:** produtos + frete dos pedidos entregues. Na análise por categoria e por vendedor, só o preço dos produtos, porque o frete não pertence a eles.
- **Categorias:** 610 produtos não têm categoria e aparecem como `sem_categoria`.

## Qualidade dos dados

Os testes em [`tests/`](tests/) conferem as premissas de que as análises dependem. São 17 testes, rodados com pytest:

- **Modelo:** nenhuma view tem chave duplicada, os joins não perdem nem duplicam linhas, os filtros de período e status valem para todos os pedidos e a receita agregada por pedido bate com a soma direta dos itens.
- **Análises:** as participações somam 100%, as faixas de atraso cobrem todos os pedidos avaliados, a retenção fica entre 0% e 100%, a curva de Pareto é crescente e a segmentação RFM dá o mesmo resultado em toda execução.

Se um teste falhar, os números do README deixam de ser confiáveis. O teste de reprodutibilidade da RFM existe porque uma versão anterior, com `NTILE`, mudava a cada execução.

## Técnicas de SQL usadas

| Técnica | Onde |
|---|---|
| CTEs encadeadas | todas as análises |
| `LAG` (mês anterior e mesmo mês do ano anterior) | 01 |
| `RANK`, `SUM() OVER ()` e soma acumulada | 02, 09 |
| Agregação condicional com `FILTER` e `AVG` sobre booleanos | 03, 04, 05 |
| `ROW_NUMBER` e `QUALIFY` para deduplicar | 05, modelo |
| Análise de coorte com `date_diff` | 06 |
| `CUME_DIST` para notas por quintil (empates recebem a mesma nota) | 07 |
| `COUNT(DISTINCT)` contra duplicação em relações 1:N | 02, 08 |
| `JOIN` com tabela de faixas via `VALUES` | 09 |
| Simulação de cenários com `CROSS JOIN` em `VALUES` | 11 |
| `GROUP BY ROLLUP` para linha de total | 10 |

## Como rodar

Precisa de Python 3.11 ou mais recente.

```bash
git clone https://github.com/pehppo/analise-sql-ecommerce.git
cd analise-sql-ecommerce
python -m venv .venv
.venv\Scripts\activate          # Windows (no Linux/macOS: source .venv/bin/activate)
pip install -r requirements.txt
```

Baixe o dataset no [Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), extraia os 9 CSVs em `data/raw/` e rode:

```bash
python main.py
```

O script cria o banco `data/olist.duckdb`, executa as consultas e salva as tabelas e os gráficos em `resultados/`. Para explorar por conta própria, abra o banco com o DuckDB e consulte as views (`pedidos_entregues`, `valor_pedidos`, `itens`, `avaliacoes`, `segmentos_rfm`).

Para rodar os testes de qualidade:

```bash
pytest
```

## Estrutura

```
sql/
  modelo.sql          views de limpeza usadas por todas as análises
  analises/           uma consulta por pergunta de negócio e por recomendação
src/
  config.py           caminhos e lista de tabelas
  database.py         carrega os CSVs no DuckDB e aplica o modelo
  analyses.py         executa as consultas e salva os CSVs
  charts.py           gera os gráficos
tests/                testes de qualidade dos dados e dos resultados (pytest)
resultados/           resultados em CSV e gráficos em PNG
data/                 instruções para baixar os dados (os CSVs não vão para o Git)
main.py               roda tudo
pyproject.toml        configuração do pytest
```

## Limitações

- A base cobre só os pedidos feitos na Olist entre 2016 e 2018, e não necessariamente reflete o e-commerce brasileiro como um todo.
- Não há dados de custo, então a análise fala de receita, não de lucro.
- Os segmentos RFM usam regras definidas para esta base, em que a frequência quase não varia. Não é um modelo validado.
- Os cenários das recomendações são estimativas simples, com premissas explícitas. Servem para comparar o tamanho das oportunidades, não para prever o resultado de uma campanha.

---

Feito por **Pedro Stevanato** · [LinkedIn](https://www.linkedin.com/in/pehstevanato/) · pehstevanato@gmail.com · Código sob licença [MIT](LICENSE); os dados seguem a licença do dataset no Kaggle.
