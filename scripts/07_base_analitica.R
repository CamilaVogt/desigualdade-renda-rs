# Fase 4 — Base analítica do RS (nível de pessoa; fica em data/processed/, NUNCA publicar).
# Reúne universo principal (D10), versões de robustez (D20), recortes (D18), território (D12),
# medida secundária (D14) e as variáveis de desenho (D15).
#
# Saídas: data/processed/base_analitica_43.parquet, data/processed/domicilios_estrato_43.parquet,
#         outputs/tabelas/r4_base_contagens.csv (agregados de conferência)
# Rodar da raiz:  Rscript -e "source('scripts/07_base_analitica.R', encoding = 'UTF-8')"

source("scripts/00_config.R", encoding = "UTF-8")
suppressPackageStartupMessages({ library(data.table); library(arrow) })

p <- as.data.table(read_parquet(file.path(CFG$dir_processed, "pessoas_43.parquet"),
  col_select = c("P0080", "P0090", "P0100", "P0101", "P0111", "P0130", "P0140", "P0150", "P0170",
                 "P0181", "P0210", "P0760", "P0950", "P0990", "P1070", "P1080", "P1110",
                 "MP1080", "MP1100")))
d <- as.data.table(read_parquet(file.path(CFG$dir_processed, "domicilios_43.parquet"),
  col_select = c("D0100", "D0090", "D0111", "D0150", "D0350", "D0360")))
terr <- fread("dados_auxiliares/territorio_rs.csv", colClasses = "character", encoding = "UTF-8")

# ---- desenho (D15): domicílios da população por AP = soma dos pesos de todos os domicílios da AP
fpc <- d[, .(N_dom_ap = sum(D0111)), by = .(P0090 = D0090)]
dom_estrato <- d[, .(D0100, D0090)]
p <- merge(p, d[, .(D0100, D0150, D0350, D0360)], by.x = "P0100", by.y = "D0100", all.x = TRUE)
p <- merge(p, fpc, by = "P0090", all.x = TRUE)
stopifnot(!anyNA(p$N_dom_ap))

elegivel <- !p$P0170 %chin% c("17", "18", "19")
p[, `:=`(
  univ_principal = P0130 == "01" & elegivel & !is.na(D0360),
  univ_r5 = P0130 %chin% c("01", "05") & elegivel & !is.na(D0360),
  univ_todos_perm = P0130 == "01"
)]
# R2: D0350 / D0150 (todos os moradores no denominador), para todos os moradores de permanentes
p[, renda_r2 := fifelse(univ_todos_perm, D0350 / D0150, NA_real_)]
# R3: soma de P1110 de TODOS os moradores (inclusive 17-19) / D0150. P1110 em branco (< 10 anos) = 0
p[, renda_r3 := fifelse(univ_todos_perm,
                        sum(fifelse(is.na(P1110), 0, P1110)) / D0150[1], NA_real_), by = P0100]
# R6: domicílio com alguma renda imputada entre os moradores elegíveis (marca 1 = "Imputado")
p[, elegivel_tmp := elegivel]
p[, dom_imputado := any((MP1080 %chin% "1" | MP1100 %chin% "1") & elegivel_tmp), by = P0100]
p[, elegivel_tmp := NULL]

# ---- recortes (D18): atributos da própria pessoa; ignorados = NA (ficam nos totais)
p[, sexo := fcase(P0150 == "1", "Homens", P0150 == "2", "Mulheres", default = NA_character_)]
# D26: sexo da pessoa responsável pelo domicílio (P0170 = 01 "Responsável"), atribuído a todos os moradores
p[, sexo_responsavel := {
  s <- sexo[P0170 == "01"]
  if (length(s) == 1L && !is.na(s)) fifelse(s == "Homens", "Responsável homem", "Responsável mulher") else NA_character_
}, by = P0100]
p[, cor_raca := fcase(P0210 == "1", "Branca", P0210 == "2", "Preta", P0210 == "3", "Amarela",
                      P0210 == "4", "Parda", P0210 == "5", "Indígena", default = NA_character_)]
p[, cor_raca_2 := fcase(P0210 == "1", "Branca", P0210 %chin% c("2", "4"), "Preta ou parda",
                        default = NA_character_)]
p[, faixa_etaria := fcase(P0181 <= 14, "0 a 14 anos", P0181 <= 29, "15 a 29 anos",
                          P0181 <= 44, "30 a 44 anos", P0181 <= 59, "45 a 59 anos",
                          P0181 >= 60, "60 anos ou mais")]
p[, escolaridade := fifelse(P0181 >= 25, fcase(
  P0760 %chin% c("1", "2"), "1 Sem instrução ou fundamental incompleto",
  P0760 %chin% c("3", "4"), "2 Fundamental completo ou médio incompleto",
  P0760 %chin% c("5", "6"), "3 Médio completo ou superior incompleto",
  P0760 == "7", "4 Superior completo", default = NA_character_), NA_character_)]
p[, situacao := fcase(P0140 == "1", "Urbana", P0140 == "2", "Rural", default = NA_character_)]

# ---- território (D12)
p <- merge(p, terr[, .(P0080 = cod_municipio, nome_municipio, cod_rgi, nome_rgi, cod_rgint,
                       nome_rgint, cod_corede, nome_corede, rm_porto_alegre)], by = "P0080", all.x = TRUE)
stopifnot(!anyNA(p$nome_municipio), !anyNA(p$nome_corede))
p[, rm_poa := fifelse(rm_porto_alegre == "TRUE", "RM de Porto Alegre", "Demais municípios")]

# ---- medida secundária (D14): P1080, ocupados de 14 anos ou mais, P1070 = 1, permanentes,
#      condições 17-19 incluídas. Robustez: 16-64 anos; não remunerados (P0990 = 09) com zero.
p[, univ_trabalho := P0130 == "01" & P0181 >= 14 & P0950 %chin% "1" & P1070 %chin% "1" & !is.na(P1080)]
p[, nao_remunerado := P0130 == "01" & P0181 >= 14 & P0950 %chin% "1" & P0990 %chin% "09" & is.na(P1070)]
p[, renda_trabalho := fcase(univ_trabalho, P1080, nao_remunerado, 0, default = NA_real_)]

base <- p[, .(P0080, P0090, P0100, P0101, P0111, N_dom_ap, P0130, P0170, P0181,
              univ_principal, univ_r5, univ_todos_perm, dom_imputado,
              renda = D0360, renda_r2, renda_r3,
              sexo, sexo_responsavel, cor_raca, cor_raca_2, faixa_etaria, escolaridade, situacao,
              nome_municipio, cod_rgi, nome_rgi, cod_rgint, nome_rgint, cod_corede, nome_corede, rm_poa,
              univ_trabalho, nao_remunerado, renda_trabalho)]
setorder(base, P0100, P0101)
write_parquet(base, file.path(CFG$dir_processed, "base_analitica_43.parquet"), compression = "zstd")
write_parquet(dom_estrato, file.path(CFG$dir_processed, "domicilios_estrato_43.parquet"), compression = "zstd")

cont <- rbindlist(list(
  base[, .(item = "Pessoas no arquivo", registros = .N, populacao = sum(P0111))],
  base[univ_principal == TRUE, .(item = "Universo principal (D10)", registros = .N, populacao = sum(P0111))],
  base[univ_principal == TRUE & dom_imputado == TRUE, .(item = "  em domicílio com renda imputada (sai em R6)", registros = .N, populacao = sum(P0111))],
  base[univ_r5 == TRUE, .(item = "R5: inclui improvisados", registros = .N, populacao = sum(P0111))],
  base[univ_todos_perm == TRUE, .(item = "R2/R3: todos os moradores de permanentes", registros = .N, populacao = sum(P0111))],
  base[univ_trabalho == TRUE, .(item = "Trabalho: ocupados 14+ com P1080 (D14)", registros = .N, populacao = sum(P0111))],
  base[univ_trabalho == TRUE & P0181 %between% c(16, 64), .(item = "  dos quais 16 a 64 anos", registros = .N, populacao = sum(P0111))],
  base[nao_remunerado == TRUE, .(item = "Trabalho: não remunerados 14+ (robustez, renda zero)", registros = .N, populacao = sum(P0111))]
))
cont[, populacao := round(populacao)]
fwrite(cont, file.path(CFG$dir_tabelas, "r4_base_contagens.csv"), bom = TRUE)
print(cont)
