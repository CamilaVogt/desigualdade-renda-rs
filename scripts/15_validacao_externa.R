# Fase 5 — Validação externa contra valores publicados pelo IBGE (D13).
#   Rscript -e "source('scripts/15_validacao_externa.R', encoding = 'UTF-8')"
#
# Referências (dados_auxiliares/, somente leitura):
#   - populacao_oficial_uf_2022.csv          SIDRA 4709, v. 93 "População residente", UFs (análise nacional)
#   - populacao_oficial_municipios_rs_2022.csv SIDRA 4709, v. 93, municípios do RS (baixado em 22/12/2026,
#       https://apisidra.ibge.gov.br/values/t/4709/n6/in%20n3%2043/v/93/p/2022)
#   - gini_ibge_sidra10301.csv               SIDRA 10301, v. 13418, Brasil e UFs, 3 casas decimais
#   - gini_ibge_sidra10301_api_20261222.csv  a mesma tabela, consultada de novo na API em 22/12/2026
#   - gini_trabalho_ibge_sidra10302.csv       SIDRA 10302, v. 1442 (trabalho, ocupados 14+), baixada em 22/12/2026
#       https://apisidra.ibge.gov.br/values/t/10302/n1/all/n3/all/v/1442/p/2022
# A tabela 10301 se refere aos "moradores em domicílios particulares permanentes ocupados, exclusive
# os cuja condição no domicílio era pensionista, empregado(a) doméstico(a) ou parente do(a)
# empregado(a) doméstico(a)", o mesmo universo de D10. Ela só tem níveis N1 a N3 (sem municípios).
# Saídas: outputs/tabelas/v5_*.csv (só agregados).

source("scripts/00_config.R", encoding = "UTF-8")
suppressPackageStartupMessages({ library(data.table); library(arrow) })
t0 <- Sys.time()
AUX <- "dados_auxiliares"
TAB <- function(x) fread(file.path(CFG$dir_tabelas, x), encoding = "UTF-8")

# ---------------------------------------------------------------------------
# 1. População: soma dos pesos de TODOS os moradores (qualquer espécie e condição) × SIDRA 4709
# ---------------------------------------------------------------------------
p <- as.data.table(read_parquet(file.path(CFG$dir_processed, "pessoas_43.parquet"), col_select = c("P0080", "P0111")))
p[, P0111 := as.numeric(P0111)]
of_mun <- fread(file.path(AUX, "populacao_oficial_municipios_rs_2022.csv"), encoding = "UTF-8",
                colClasses = c(cod_municipio = "character"))
of_uf <- fread(file.path(AUX, "populacao_oficial_uf_2022.csv"), encoding = "UTF-8")
stopifnot(nrow(of_mun) == 497L, sum(of_mun$pop_oficial) == of_uf[cod_uf == 43, pop_oficial])

mun_amostra <- p[, .(n_pessoas_amostra = .N, pop_ponderada = sum(P0111)), by = .(cod_municipio = as.character(P0080))]
r4m <- TAB("r4_municipios.csv")[, .(cod_municipio = as.character(codigo), nome_municipio, pop_universo_d10 = populacao)]
vm <- Reduce(function(a, b) merge(a, b, by = "cod_municipio", all = TRUE), list(of_mun, mun_amostra, r4m))
vm[, `:=`(dif = pop_ponderada - pop_oficial, dif_pct = 100 * (pop_ponderada - pop_oficial) / pop_oficial,
          pct_no_universo_d10 = 100 * pop_universo_d10 / pop_oficial)]
vm[, aprovado := !is.na(dif) & abs(dif) < 0.5]   # peso calibrado: diferença deve ser só de arredondamento
setorder(vm, cod_municipio)
fwrite(vm[, .(cod_municipio, nome_municipio, n_pessoas_amostra, pop_ponderada, pop_oficial, dif, dif_pct,
              pop_universo_d10, pct_no_universo_d10, aprovado)],
       file.path(CFG$dir_tabelas, "v5_populacao_municipios.csv"), bom = TRUE)

pop_d10_rs <- TAB("r4_estimativas_rs.csv")[particao == "estado" & indicador == "gini"]
base_c <- TAB("r4_base_contagens.csv")
vest <- data.table(
  nivel = "Rio Grande do Sul",
  pop_ponderada = sum(p$P0111), pop_oficial = of_uf[cod_uf == 43, pop_oficial],
  municipios_aprovados = vm[aprovado == TRUE, .N], municipios_total = nrow(vm),
  dif_max_abs_municipio = vm[, max(abs(dif), na.rm = TRUE)],
  pop_universo_d10 = vm[, sum(pop_universo_d10, na.rm = TRUE)])
vest[, `:=`(dif = pop_ponderada - pop_oficial, pct_no_universo_d10 = 100 * pop_universo_d10 / pop_oficial)]
fwrite(vest, file.path(CFG$dir_tabelas, "v5_populacao_rs.csv"), bom = TRUE)

# ---------------------------------------------------------------------------
# 2. Gini: universo D10 (Fase 4, script 12) × SIDRA 10301 (3 casas decimais)
# ---------------------------------------------------------------------------
gi <- fread(file.path(AUX, "gini_ibge_sidra10301.csv"), encoding = "UTF-8", colClasses = c(cod = "character"))
uf <- TAB("r4_uf_d10.csv")[, .(cod = as.character(cod_uf), sigla = sigla_uf, gini, ep_gini, ic95_inf_gini, ic95_sup_gini)]
br <- TAB("r4_brasil_d10.csv")[, .(cod = "BR", sigla = "BR", gini, ep_gini, ic95_inf_gini, ic95_sup_gini)]
vg <- merge(gi, rbind(br, uf), by = "cod", all = TRUE)
vg[, `:=`(gini_arred = round(gini, 3), dif = gini - gini_ibge)]
vg[, `:=`(igual_arredondado = gini_arred == gini_ibge,
          # o valor publicado, arredondado, é compatível com o nosso se a diferença cabe no arredondamento
          dentro_arredondamento = abs(dif) <= 0.0005 + 1e-9,
          ibge_no_ic95 = gini_ibge >= ic95_inf_gini - 0.0005 & gini_ibge <= ic95_sup_gini + 0.0005)]
vg[, ordem := fifelse(cod == "BR", 0L, suppressWarnings(as.integer(cod)))]
setorder(vg, ordem); vg[, ordem := NULL]
fwrite(vg, file.path(CFG$dir_tabelas, "v5_gini_ibge.csv"), bom = TRUE)

# 2b. Integridade do arquivo da 10301: valores arquivados × nova consulta à API (22/12/2026)
gi_api <- fread(file.path(AUX, "gini_ibge_sidra10301_api_20261222.csv"), encoding = "UTF-8", colClasses = c(cod = "character"))
chk_arq <- merge(gi, gi_api, by = "cod", suffixes = c("_arquivado", "_api"))
n_dif_arq <- chk_arq[gini_ibge_arquivado != gini_ibge_api, .N]

# 2c. Medida secundária D14 (trabalho, ocupados 14+) × SIDRA 10302 (v. 1442; só RS foi estimado)
g10302 <- fread(file.path(AUX, "gini_trabalho_ibge_sidra10302.csv"), encoding = "UTF-8", colClasses = c(cod = "character"))
tr <- TAB("r4_trabalho_estimativas.csv")[particao == "estado" & indicador == "gini"]
vt <- data.table(cod = "43", medida = "rendimento de todos os trabalhos, ocupados 14+ (D14)",
                 gini = tr$estimativa, ep_gini = tr$ep, ic95_inf_gini = tr$ic95_inf, ic95_sup_gini = tr$ic95_sup,
                 gini_ibge = g10302[cod == "43", gini_ibge])
vt[, `:=`(gini_arred = round(gini, 3), dif = gini - gini_ibge)]
vt[, `:=`(igual_arredondado = gini_arred == gini_ibge,
          ibge_no_ic95 = gini_ibge >= ic95_inf_gini - 0.0005 & gini_ibge <= ic95_sup_gini + 0.0005)]
fwrite(vt, file.path(CFG$dir_tabelas, "v5_gini_trabalho_ibge.csv"), bom = TRUE)

# O RS na Fase 4 (script 08, desenho D3) deve coincidir com o RS do script 12
dif_rs_08_12 <- abs(pop_d10_rs$estimativa - uf[cod == "43", gini])

# ---------------------------------------------------------------------------
# 3. Resumo
# ---------------------------------------------------------------------------
res <- data.table(
  checagem = c("População do RS (soma dos pesos × SIDRA 4709)",
               "População dos 497 municípios (soma dos pesos × SIDRA 4709)",
               "Gini do Brasil e das 27 UFs igual ao publicado após arredondar para 3 casas (SIDRA 10301)",
               "Gini publicado dentro do IC 95% (Brasil e 27 UFs)",
               "Gini do RS: script 08 (Fase 4) × script 12",
               "Arquivo da SIDRA 10301 × nova consulta à API",
               "Gini do trabalho (D14) do RS: publicado (SIDRA 10302) dentro do IC 95%"),
  resultado = c(sprintf("diferença %s pessoas", format(round(vest$dif), big.mark = ".", decimal.mark = ",")),
                sprintf("%d de %d com diferença < 0,5 pessoa", vest$municipios_aprovados, vest$municipios_total),
                sprintf("%d de %d", vg[igual_arredondado == TRUE, .N], nrow(vg)),
                sprintf("%d de %d", vg[ibge_no_ic95 == TRUE, .N], nrow(vg)),
                sprintf("diferença %.1e", dif_rs_08_12),
                sprintf("%d diferenças em %d unidades", n_dif_arq, nrow(chk_arq)),
                sprintf("nosso %s, IC [%s; %s]; publicado %s", format(round(vt$gini, 4), decimal.mark = ","),
                        format(round(vt$ic95_inf_gini, 4), decimal.mark = ","), format(round(vt$ic95_sup_gini, 4), decimal.mark = ","),
                        sub(".", ",", sprintf("%.3f", vt$gini_ibge), fixed = TRUE))),
  aprovado = c(abs(vest$dif) < 0.5, vest$municipios_aprovados == 497L,
               all(vg$igual_arredondado), all(vg$ibge_no_ic95), dif_rs_08_12 < 1e-9,
               n_dif_arq == 0L && nrow(chk_arq) == 28L, vt$ibge_no_ic95))
fwrite(res, file.path(CFG$dir_tabelas, "v5_resumo_validacao.csv"), bom = TRUE)
print(res)
print(vg[, .(cod, sigla, gini_ibge, gini = round(gini, 4), dif = round(dif, 4), igual_arredondado, ibge_no_ic95)])
cat("Municípios: dif. máx. abs.", vest$dif_max_abs_municipio, "; % no universo D10 (min/mediana/max):",
    vm[, round(quantile(pct_no_universo_d10, c(0, .5, 1), na.rm = TRUE), 1)], "\n")
cat("OK.", round(as.numeric(difftime(Sys.time(), t0, units = "mins")), 1), "min\n")
