# Fase 4 — Medida secundária (D14): rendimento habitual de todos os trabalhos (P1080),
# ocupados de 14 anos ou mais com P1070 = 1, em domicílios particulares permanentes
# (condições 17 a 19 incluídas). Robustez: 16 a 64 anos; não remunerados com renda zero.
# Incerteza: Gini linearizado (D3); demais por bootstrap de Rao-Wu (R = 500, semente 20220731).
#
# Saídas: outputs/tabelas/r4_trabalho_estimativas.csv, r4_trabalho_robustez.csv
# Rodar da raiz:  Rscript -e "source('scripts/10_trabalho.R', encoding = 'UTF-8')"  (~15 min)

source("scripts/00_config.R", encoding = "UTF-8")
suppressPackageStartupMessages({
  library(data.table); library(arrow); library(survey); library(convey)
  pkgload::load_all(".", quiet = TRUE)
})
t0 <- Sys.time()
SEMENTE <- 20220731L
R_BOOT <- as.integer(Sys.getenv("R_BOOT", "500"))

base <- as.data.table(read_parquet(file.path(CFG$dir_processed, "base_analitica_43.parquet")))
dom_estrato <- as.data.table(read_parquet(file.path(CFG$dir_processed, "domicilios_estrato_43.parquet")))
base[, faixa_trabalho := fcase(P0181 >= 14 & P0181 <= 29, "14 a 29 anos", P0181 <= 44, "30 a 44 anos",
                               P0181 <= 59, "45 a 59 anos", P0181 >= 60, "60 anos ou mais")]
base[, estado := "Rio Grande do Sul"]
base[, y0 := fifelse(univ_trabalho, renda_trabalho, 0)]

PARTICOES <- c(estado = "estado", sexo = "sexo", cor_raca = "cor_raca", cor_raca_2 = "cor_raca_2",
               faixa_etaria = "faixa_trabalho", escolaridade = "escolaridade", situacao = "situacao",
               regiao_intermediaria = "nome_rgint")
U <- base[univ_trabalho == TRUE][order(renda_trabalho)]
U[, pos := match(P0100, dom_estrato$D0100)]
estrato_int <- as.integer(factor(dom_estrato$D0090))

resumir <- function(wcol, com_n = FALSE) rbindlist(lapply(names(PARTICOES), function(pt) {
  cl <- PARTICOES[[pt]]
  x <- U[!is.na(get(cl)), c(if (com_n) list(n_pessoas = .N, n_domicilios = uniqueN(P0100)),
                            as.list(indicadores_resumo(renda_trabalho, get(wcol), decimos = FALSE))), by = cl]
  setnames(x, cl, "categoria"); x[, particao := pt]
}))
pontual <- resumir("P0111", com_n = TRUE)

set.seed(SEMENTE)
reps <- vector("list", R_BOOT)
for (r in seq_len(R_BOOT)) {
  m <- multiplicadores_rao_wu(estrato_int)
  set(U, j = "wr", value = U$P0111 * m[U$pos])
  reps[[r]] <- resumir("wr")[, replica := r]
  if (r %% 100 == 0) cat("réplica", r, format(Sys.time(), "%H:%M"), "\n")
}
reps <- rbindlist(reps)
fwrite(reps, file.path(CFG$dir_processed, "NAO_PUBLICAR_replicas_bootstrap_trabalho.csv"))

ind <- setdiff(names(pontual), c("categoria", "particao", "n_pessoas", "n_domicilios", "populacao"))
lp <- melt(pontual, id.vars = c("particao", "categoria", "n_pessoas", "n_domicilios", "populacao"),
           measure.vars = ind, variable.name = "indicador", value.name = "estimativa", variable.factor = FALSE)
lb <- melt(reps, id.vars = c("particao", "categoria", "replica"), measure.vars = ind,
           variable.name = "indicador", value.name = "v", variable.factor = FALSE)
est <- merge(lp[!is.na(estimativa)], lb[, .(ep_bootstrap = sd(v, na.rm = TRUE)), by = .(particao, categoria, indicador)],
             by = c("particao", "categoria", "indicador"), all.x = TRUE)

des <- desenho_censo(base)
gini_lin <- function(mascara, var = "~y0") {
  des$variables$dom_tmp <- mascara
  g <- svygini(as.formula(var), subset(des, dom_tmp))
  c(unname(coef(g)), as.numeric(SE(g)))
}
lin <- rbindlist(lapply(names(PARTICOES), function(pt) {
  cl <- PARTICOES[[pt]]
  rbindlist(lapply(sort(unique(na.omit(U[[cl]]))), function(ct) {
    g <- gini_lin(base$univ_trabalho & !is.na(base[[cl]]) & base[[cl]] == ct)
    data.table(particao = pt, categoria = ct, indicador = "gini", gini_convey = g[1], ep_linearizado = g[2])
  }))
}))
est <- merge(est, lin, by = c("particao", "categoria", "indicador"), all.x = TRUE)
est[, ep := fifelse(indicador == "gini", ep_linearizado, ep_bootstrap)]
est[, metodo_ep := fifelse(indicador == "gini", "linearização (convey, D3)", sprintf("bootstrap Rao-Wu (R = %d)", R_BOOT))]
est[, `:=`(ic95_inf = estimativa - 1.96 * ep, ic95_sup = estimativa + 1.96 * ep)]
est[!indicador %in% c("gini", "theil_t", "atkinson_05"),
    classificacao := classificar_divulgacao(n_pessoas, n_domicilios, estimativa, ep, "razao")]
est[indicador %in% c("gini", "theil_t", "atkinson_05"),
    classificacao := classificar_divulgacao(n_pessoas, n_domicilios, estimativa, ep, "indice")]
est[, ordem := match(particao, names(PARTICOES))]; setorder(est, ordem, categoria, indicador); est[, ordem := NULL]
fwrite(est, file.path(CFG$dir_tabelas, "r4_trabalho_estimativas.csv"), bom = TRUE)

# ---- robustez da medida secundária (estado)
rob <- list()
add_rob <- function(versao, mascara, y, w) {
  g <- gini_lin(mascara)
  rob[[length(rob) + 1L]] <<- data.table(versao = versao, n_pessoas = sum(mascara), populacao = sum(w),
    gini = gini_ponderado(y, w), ep_gini = g[2], media = sum(y * w) / sum(w),
    palma = razao_palma(y, w), s80_s20 = razao_s80_s20(y, w))
}
u <- base[univ_trabalho == TRUE]
add_rob("Principal: ocupados 14+ com rendimento (D14)", base$univ_trabalho, u$renda_trabalho, u$P0111)
u2 <- u[P0181 %between% c(16, 64)]
add_rob("Robustez: 16 a 64 anos", base$univ_trabalho & base$P0181 %between% c(16, 64), u2$renda_trabalho, u2$P0111)
u3 <- base[univ_trabalho == TRUE | nao_remunerado == TRUE]
add_rob("Robustez: inclui não remunerados com renda zero", base$univ_trabalho | base$nao_remunerado, u3$renda_trabalho, u3$P0111)
u4 <- u[!P0170 %chin% c("17", "18", "19")]
add_rob("Robustez: exclui condições 17 a 19", base$univ_trabalho & !base$P0170 %chin% c("17", "18", "19"), u4$renda_trabalho, u4$P0111)
rob <- rbindlist(rob)
rob[, `:=`(ic95_inf_gini = gini - 1.96 * ep_gini, ic95_sup_gini = gini + 1.96 * ep_gini,
           dif_gini_vs_principal = gini - gini[1])]
fwrite(rob, file.path(CFG$dir_tabelas, "r4_trabalho_robustez.csv"), bom = TRUE)
cat("OK.", format(difftime(Sys.time(), t0, units = "mins"), digits = 3), "\n")
print(rob); print(est[particao == "estado"])
