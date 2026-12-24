# Fase 4 — Sensibilidade (D20): versões R1 a R6 no estado e nos municípios.
#   R1 sem zeros · R2 D0350/D0150 · R3 P1110 de todos os moradores / D0150 · R4a exclui os 0,1%
#   de maior renda · R4b winsoriza no p99,9 · R5 inclui improvisados · R6 exclui domicílios com
#   renda imputada (diagnóstico).
# Estado: todos os indicadores + Gini com EP linearizado (D3). Municípios: Gini pontual por versão,
# comparado com o principal (requer r4_municipios.csv do script 09).
#
# Saídas: outputs/tabelas/r4_sensibilidade_estado.csv, r4_sensibilidade_municipios.csv,
#         r4_sensibilidade_municipios_detalhe.csv
# Rodar da raiz:  Rscript -e "source('scripts/11_sensibilidade.R', encoding = 'UTF-8')"  (~10 min)

source("scripts/00_config.R", encoding = "UTF-8")
suppressPackageStartupMessages({
  library(data.table); library(arrow); library(survey); library(convey)
  pkgload::load_all(".", quiet = TRUE)
})
t0 <- Sys.time()
base <- as.data.table(read_parquet(file.path(CFG$dir_processed, "base_analitica_43.parquet")))

p999 <- base[univ_principal == TRUE, quantil_ponderado(renda, P0111, 0.999)]
VERSOES <- list(
  principal = list(rotulo = "Principal (D10, com zeros)", univ = quote(univ_principal), y = quote(renda)),
  R1 = list(rotulo = "R1: sem renda zero", univ = quote(univ_principal & renda > 0), y = quote(renda)),
  R2 = list(rotulo = "R2: D0350 / D0150 (todos os moradores)", univ = quote(univ_todos_perm), y = quote(renda_r2)),
  R3 = list(rotulo = "R3: P1110 de todos os moradores / D0150", univ = quote(univ_todos_perm), y = quote(renda_r3)),
  R4a = list(rotulo = "R4a: exclui os 0,1% de maior renda", univ = quote(univ_principal & renda <= p999), y = quote(renda)),
  R4b = list(rotulo = "R4b: winsorização no percentil 99,9", univ = quote(univ_principal), y = quote(pmin(renda, p999))),
  R5 = list(rotulo = "R5: inclui domicílios improvisados", univ = quote(univ_r5), y = quote(renda)),
  R6 = list(rotulo = "R6: exclui domicílios com renda imputada", univ = quote(univ_principal & !dom_imputado), y = quote(renda))
)
for (v in names(VERSOES)) {
  base[, (paste0("u_", v)) := eval(VERSOES[[v]]$univ)]
  base[, (paste0("y_", v)) := fifelse(get(paste0("u_", v)), eval(VERSOES[[v]]$y), 0)]
}
des <- desenho_censo(base)

est <- rbindlist(lapply(names(VERSOES), function(v) {
  m <- base[[paste0("u_", v)]]
  y <- base[[paste0("y_", v)]][m]; w <- base$P0111[m]
  des$variables$dom_tmp <- m
  g <- svygini(as.formula(paste0("~y_", v)), subset(des, dom_tmp))
  cat(v, format(Sys.time(), "%H:%M"), "\n")
  data.table(versao = v, descricao = VERSOES[[v]]$rotulo, n_pessoas = sum(m),
             t(indicadores_resumo(y, w, decimos = FALSE)), ep_gini = as.numeric(SE(g)))
}))
est[, `:=`(ic95_inf_gini = gini - 1.96 * ep_gini, ic95_sup_gini = gini + 1.96 * ep_gini)]
cols <- c("gini", "theil_t", "atkinson_05", "palma", "s80_s20", "media", "parcela_1_mais_ricos")
for (cc in cols) est[, (paste0("dif_", cc)) := get(cc) - get(cc)[versao == "principal"]]
est[, dif_gini_em_ep := dif_gini / ep_gini[versao == "principal"]]
est[, limiar_p999 := fifelse(versao %in% c("R4a", "R4b"), p999, NA_real_)]
fwrite(est, file.path(CFG$dir_tabelas, "r4_sensibilidade_estado.csv"), bom = TRUE)

# ---- municípios
mun_ref <- fread(file.path(CFG$dir_tabelas, "r4_municipios.csv"), colClasses = c(codigo = "character"))
det <- rbindlist(lapply(names(VERSOES), function(v) {
  base[get(paste0("u_", v)) == TRUE, .(gini = gini_ponderado(get(paste0("y_", v)), P0111)), by = .(codigo = P0080)][, versao := v]
}))
det <- merge(det, mun_ref[, .(codigo, nome_municipio, gini_principal = gini, semi_ic95_principal = semi_ic95_gini)], by = "codigo")
fwrite(det, file.path(CFG$dir_tabelas, "r4_sensibilidade_municipios_detalhe.csv"), bom = TRUE)
top10 <- function(x) x[order(-gini)][1:10, codigo]
ref10 <- top10(det[versao == "principal"])
res <- det[, .(n_municipios = .N,
               spearman_vs_principal = cor(gini, gini_principal, method = "spearman"),
               dif_media = mean(gini - gini_principal), dif_abs_media = mean(abs(gini - gini_principal)),
               dif_abs_maxima = max(abs(gini - gini_principal)),
               municipios_dif_maior_que_semi_ic = sum(abs(gini - gini_principal) > semi_ic95_principal),
               top10_mantidos = length(intersect(top10(.SD), ref10))), by = versao]
res <- merge(res, est[, .(versao, descricao)], by = "versao")
fwrite(res, file.path(CFG$dir_tabelas, "r4_sensibilidade_municipios.csv"), bom = TRUE)
cat("OK.", format(difftime(Sys.time(), t0, units = "mins"), digits = 3), "\n")
print(est[, .(versao, n_pessoas, gini, ep_gini, dif_gini, dif_gini_em_ep, palma, s80_s20, media)]); print(res)
