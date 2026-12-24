# Fase 6: site Quarto (entregue em 22/12/2026)

## O que foi feito

- **`scripts/17_tabelas_site.R`** gera `site/dados/` com 25 CSVs agregados e 3 malhas GeoJSON simplificadas, e copia as 13 figuras e o texto alternativo para `site/figuras/`.
  - Os CSVs já saem com a supressão D16 aplicada: estimativas e ICs "suprimir" ficam vazios.
  - Município × cor sai sem populações.
- **O site**, em `site/`, é um projeto Quarto com `freeze: auto`. Tem 8 páginas:

  | Página | Conteúdo |
  |---|---|
  | `index.qmd` | Números-chave, quadro "O que é o índice de Gini?", 5 achados sólidos, 3 que pedem cautela, quadro sobre homens e mulheres |
  | `panorama.qmd` | Décimos, tabela de indicadores com IC, Theil-L e Atkinson 1, posição entre as UFs |
  | `territorio.qmd` | Mapa leaflet com duas camadas (Gini; comparação com o estado) e contornos de COREDEs e RM; regiões, COREDEs, municípios, correlações; município × cor e APs |
  | `grupos.qmd` | Escolaridade, cor, idade, situação, sexo, decomposição do Theil, rendimento do trabalho |
  | `robustez.qmd` | Sensibilidade (estado e municípios) e validação externa (SIDRA 4709, 10301, 10302) |
  | `metodologia.qmd` | Dados, universo, renda, indicadores, margens de erro, supressão, territórios |
  | `limitacoes.qmd` | 13 limitações |
  | `dados.qmd` | 16 tabelas para baixar |

- **Requisitos atendidos:**
  - todo número do texto é inline R lido das tabelas, incluindo semente, R do bootstrap e limites D16;
  - os títulos das seções são conclusões;
  - as figuras trazem fonte e ano;
  - as paletas são seguras para daltonismo (Okabe-Ito e viridis/magma);
  - todas as figuras têm texto alternativo (`fig-alt`, vindo de `texto_alternativo.csv`);
  - tabelas `reactable` em português, com formatação pt-BR.
- **`scripts/18_verificar_site.R`** verifica o `site/_site/`. Passou em 9 de 9 checagens (`outputs/tabelas/f6_verificacao_site.csv`):
  - nenhum arquivo binário nem `NAO_PUBLICAR`;
  - nenhuma coluna de identificação ou de peso individual;
  - o maior CSV tem 5.990 linhas;
  - nenhuma estimativa com menos de 50 pessoas;
  - nenhuma célula suprimida com valor;
  - nenhuma das rendas individuais do top 10 aparece no site;
  - o site tem 11,6 MB.

## Problemas encontrados e corrigidos na revisão

- **Erros de escopo do `data.table`:** argumentos com o mesmo nome de colunas (`indicador`, `item`) faziam filtros não filtrarem.
  - Na metodologia, o universo da análise aparecia igual ao arquivo inteiro.
  - Nas limitações, a parcela da população com renda imputada aparecia como 100%.
  - Corrigido, os valores passaram a ser 1.388.687 pessoas e 5,1%.
- **Funções de célula do `reactable` em R** quebravam as tabelas agrupadas no navegador. Foram trocadas por `colFormat(locales = "pt-BR")`.
- **Frases sem respaldo nos dados foram retiradas ou reescritas:**
  - faixa típica do Gini entre países;
  - "boa parte da desigualdade vem da distância entre lugares", quando os dados dão 7%;
  - explicações causais.
  - Também foi corrigida a afirmação de que a renda é "de julho de 2022": o dicionário não diz isso.

## Decisões

D25 (proposta) em `docs/decisoes.md`:
- site separado em `site/`, com tabelas próprias já suprimidas;
- mapa sem camada de fundo de terceiros;
- limiar P99,9 não publicado;
- parâmetros lidos do código;
- verificação automática depois de cada renderização.

## Pendências

- Licença dos dados e do código, a definir para a Fase 7. O arquivo `LICENSE` ainda é um modelo.
- Autoria ou crédito no rodapé do site, se você quiser.

## Como reproduzir e visualizar

```
Rscript -e "source('scripts/17_tabelas_site.R', encoding = 'UTF-8')"
cd site; quarto render        # QUARTO_R = R 4.4.3; apagar site/_freeze se utilidades.R ou dados mudarem
Rscript -e "source('scripts/18_verificar_site.R', encoding = 'UTF-8')"
quarto preview site --no-render   # visualização local em http://localhost:4321
```

## Complemento (22/12/2026): sexo do responsável pelo domicílio (D26)

- **Novo recorte:** sexo da pessoa responsável pelo domicílio, no estado (script 08) e por município (script 09). Ele entra junto do sexo da própria pessoa, sem substituí-lo.
- **Estimativas anteriores:** o script 08 foi rodado de novo, e as 6.000 estimativas anteriores ficaram idênticas, inclusive os EPs, porque a semente é a mesma.
- **Resultado** (de `docs/resultados_fase4.md`):
  - a razão das médias responsável homem / responsável mulher é 1,265 (EP 0,007);
  - a parcela entre grupos no Theil-T é 1,46%, contra 0,03% pelo sexo da pessoa;
  - o Gini dentro dos grupos é 0,481 nos dois;
  - nos municípios, a renda média é maior com responsável homem em 443 de 497;
  - entre as estimativas de Gini de domicílios com responsável mulher, 24 foram suprimidas e 98 pedem cautela.
- **Páginas alteradas:** Início (quadro sobre homens e mulheres), Grupos (seção nova), Território (aba nova) e Dados (arquivo novo).
- **Verificação:** o script 18 foi rodado de novo e passou em 9 de 9; os 184 testes continuam passando.
