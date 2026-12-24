# Fase 4 — Estimativas do RS: panorama, recortes (D18), regiões (D12) e decomposição do Theil.
# Incerteza (D15, D21, D22): Gini com linearização (convey, desenho D3); demais indicadores com
# bootstrap de Rao-Wu (R = 500, semente 20220731). Classificação de divulgação: D16.
#
# Saídas (agregados): outputs/tabelas/r4_estimativas_rs.csv, r4_lorenz_rs.csv,
#   r4_decomposicao_theil.csv, r4_decomposicao_theil_grupos.csv, r4_theil_l_atk1_rs.csv
# Rodar da raiz:  Rscript -e "source('scripts/08_estimativas_rs.R', encoding = 'UTF-8')"  (~30 min)

source("scripts/00_config.R", encoding = "UTF-8")
suppressPackageStartupMessages({
  library(data.table); library(arrow); library(survey); library(convey)
  pkgload::load_all(".", quiet = TRUE)
})
t0 <- Sys.time()
SEMENTE <- 20220731L
R_BOOT <- as.integer(Sys.getenv("R_BOOT", "500"))   # 500 nas análises (D15); variável só para testes rápidos

base <- as.data.table(read_parquet(file.path(CFG$dir_processed, "base_analitica_43.parquet")))
dom_estrato <- as.data.table(read_parquet(file.path(CFG$dir_processed, "domicilios_estrato_43.parquet")))
base[, renda0 := fifelse(univ_principal, renda, 0)]

PARTICOES <- c(estado = NA, sexo = "sexo", sexo_responsavel = "sexo_responsavel", cor_raca = "cor_raca", cor_raca_2 = "cor_raca_2", faixa_etaria = "faixa_etaria",
               escolaridade = "escolaridade", situacao = "situacao", rm_poa = "rm_poa",
               regiao_intermediaria = "nome_rgint", regiao_imediata = "nome_rgi", corede = "nome_corede",
               municipio = "nome_municipio")
GEOGRAFICAS <- c("rm_poa", "regiao_intermediaria", "regiao_imediata", "corede")
base[, estado := "Rio Grande do Sul"]
col_de <- function(pt) if (pt == "estado") "estado" else PARTICOES[[pt]]

U <- base[univ_principal == TRUE][order(renda)]
U[, pos := match(P0100, dom_estrato$D0100)]
stopifnot(!anyNA(U$pos))
estrato_int <- as.integer(factor(dom_estrato$D0090))

# ---------------------------------------------------------------- estimativas pontuais e n
pontual <- rbindlist(lapply(names(PARTICOES), function(pt) {
  cl <- col_de(pt)
  x <- U[!is.na(get(cl)), c(list(n_pessoas = .N, n_domicilios = uniqueN(P0100)),
                            as.list(indicadores_resumo(renda, P0111, decimos = pt == "estado"))), by = cl]
  setnames(x, cl, "categoria")
  x[, particao := pt]
}), fill = TRUE)

# ---------------------------------------------------------------- bootstrap (R = 500)
boot_rodada <- function(wr) {
  set(U, j = "wr", value = wr)
  rbindlist(lapply(names(PARTICOES), function(pt) {
    cl <- col_de(pt)
    x <- U[!is.na(get(cl)), as.list(indicadores_resumo(renda, wr, decimos = pt == "estado")),
           by = cl]
    setnames(x, cl, "categoria")
    x[, particao := pt]
  }), fill = TRUE)
}
set.seed(SEMENTE)
reps <- vector("list", R_BOOT)
for (r in seq_len(R_BOOT)) {
  m <- multiplicadores_rao_wu(estrato_int)
  reps[[r]] <- boot_rodada(U$P0111 * m[U$pos])[, replica := r]
  if (r %% 50 == 0) cat("réplica", r, format(Sys.time(), "%H:%M"), "\n")
}
reps <- rbindlist(reps, fill = TRUE)
U[, wr := NULL]
fwrite(reps, file.path(CFG$dir_processed, "NAO_PUBLICAR_replicas_bootstrap_rs.csv"))  # agregados por réplica; mantido fora de outputs por volume

indicadores <- setdiff(names(pontual), c("categoria", "particao", "n_pessoas", "n_domicilios"))
indicadores <- setdiff(indicadores, "populacao")
long_p <- melt(pontual, id.vars = c("particao", "categoria", "n_pessoas", "n_domicilios", "populacao"),
               measure.vars = indicadores, variable.name = "indicador", value.name = "estimativa",
               variable.factor = FALSE)
long_b <- melt(reps, id.vars = c("particao", "categoria", "replica"), measure.vars = indicadores,
               variable.name = "indicador", value.name = "v", variable.factor = FALSE)
ep_b <- long_b[, .(ep_bootstrap = sd(v, na.rm = TRUE), replicas_validas = sum(!is.na(v))),
               by = .(particao, categoria, indicador)]
est <- merge(long_p[!is.na(estimativa)], ep_b, by = c("particao", "categoria", "indicador"), all.x = TRUE)

# ---------------------------------------------------------------- Gini linearizado (D3)
des <- desenho_censo(base)
gini_lin <- function(desenho, mascara) {
  desenho$variables$dominio_tmp <- mascara
  r <- svygini(~renda0, subset(desenho, dominio_tmp))
  c(gini = unname(coef(r)), ep = as.numeric(SE(r)))
}
lin <- list()
lin[[1]] <- data.table(particao = "estado", categoria = "Rio Grande do Sul",
                       t(gini_lin(des, base$univ_principal)))
for (pt in setdiff(names(PARTICOES), c("estado", GEOGRAFICAS, "municipio"))) {
  cl <- PARTICOES[[pt]]
  for (ct in sort(unique(na.omit(base[univ_principal == TRUE][[cl]])))) {
    mascara <- base$univ_principal & !is.na(base[[cl]]) & base[[cl]] == ct
    lin[[length(lin) + 1L]] <- data.table(particao = pt, categoria = ct, t(gini_lin(des, mascara)))
  }
  cat("linearização:", pt, format(Sys.time(), "%H:%M"), "\n")
}
# regiões = uniões de municípios (estratos aninhados): desenho restrito é exato
# municípios: o EP linearizado oficial está em r4_municipios.csv (script 09); aqui, bootstrap
for (pt in GEOGRAFICAS) {
  cl <- PARTICOES[[pt]]
  for (ct in sort(unique(base[[cl]]))) {
    sub <- base[get(cl) == ct]
    lin[[length(lin) + 1L]] <- data.table(particao = pt, categoria = ct,
                                          t(gini_lin(desenho_censo(sub), sub$univ_principal)))
  }
  cat("linearização:", pt, format(Sys.time(), "%H:%M"), "\n")
}
lin <- rbindlist(lin)
setnames(lin, c("gini", "ep"), c("gini_convey", "ep_linearizado"))
est <- merge(est, lin[, .(particao, categoria, indicador = "gini", gini_convey, ep_linearizado)],
             by = c("particao", "categoria", "indicador"), all.x = TRUE)
est[, ep := fifelse(indicador == "gini" & !is.na(ep_linearizado), ep_linearizado, ep_bootstrap)]
est[, metodo_ep := fifelse(indicador == "gini" & !is.na(ep_linearizado), "linearização (convey, D3)",
                           sprintf("bootstrap Rao-Wu (R = %d)", R_BOOT))]
est[, `:=`(ic95_inf = estimativa - 1.96 * ep, ic95_sup = estimativa + 1.96 * ep)]
TIPO_INDICE <- c("gini", "theil_t", "atkinson_05")
est[, classificacao := classificar_divulgacao(n_pessoas, n_domicilios, estimativa, ep,
                                              tipo = "indice")]
est[!indicador %in% TIPO_INDICE, classificacao :=
      classificar_divulgacao(n_pessoas, n_domicilios, estimativa, ep, tipo = "razao")]
est[, ordem_particao := match(particao, names(PARTICOES))]
setorder(est, ordem_particao, categoria, indicador)
est[, ordem_particao := NULL]
fwrite(est, file.path(CFG$dir_tabelas, "r4_estimativas_rs.csv"), bom = TRUE)

# ---------------------------------------------------------------- Lorenz e decomposição
lor <- lorenz_ponderada(U$renda, U$P0111, pontos = seq(0, 1, by = 0.01))
fwrite(as.data.table(lor), file.path(CFG$dir_tabelas, "r4_lorenz_rs.csv"), bom = TRUE)

dec <- list(); decg <- list()
for (pt in setdiff(names(PARTICOES), "estado")) {
  cl <- PARTICOES[[pt]]
  x <- U[!is.na(get(cl))]
  dT <- decompor_theil(x$renda, x$P0111, x[[cl]], indice = "T")
  xp <- x[renda > 0]
  dL <- decompor_theil(xp$renda, xp$P0111, xp[[cl]], indice = "L")
  # bootstrap da parcela entre (Theil-T) a partir dos agregados por grupo de cada réplica
  rb <- reps[particao == pt, .(W = populacao, mu = media, Tg = theil_t, replica)]
  rb <- rb[, {
    mu_t <- sum(W * mu) / sum(W); s <- W * mu / sum(W * mu)
    entre <- sum(s * log(mu / mu_t)); dentro <- sum(s * Tg)
    .(parcela_entre = entre / (entre + dentro))
  }, by = replica]
  dec[[pt]] <- data.table(particao = pt, grupos = nrow(dT$grupos), n_pessoas = nrow(x),
    theil_t_total = dT$total, theil_t_entre = dT$entre, theil_t_dentro = dT$dentro,
    parcela_entre_t = dT$parcela_entre, ep_parcela_entre_t = sd(rb$parcela_entre),
    theil_l_total_r1 = dL$total, parcela_entre_l_r1 = dL$parcela_entre)
  decg[[pt]] <- data.table(particao = pt, dT$grupos)
}
dec <- rbindlist(dec)
dec[, `:=`(ic95_inf_parcela_entre_t = parcela_entre_t - 1.96 * ep_parcela_entre_t,
           ic95_sup_parcela_entre_t = parcela_entre_t + 1.96 * ep_parcela_entre_t)]
fwrite(dec, file.path(CFG$dir_tabelas, "r4_decomposicao_theil.csv"), bom = TRUE)
fwrite(rbindlist(decg), file.path(CFG$dir_tabelas, "r4_decomposicao_theil_grupos.csv"), bom = TRUE)

# ---------------------------------------------------------------- Theil-L e Atkinson 1 (R1, positivos)
dpos <- subset(des, univ_principal & renda0 > 0)
tl <- svygei(~renda0, dpos, epsilon = 0); a1 <- svyatk(~renda0, dpos, epsilon = 1)
a05p <- svyatk(~renda0, dpos, epsilon = 0.5); ttp <- svygei(~renda0, dpos, epsilon = 1)
r1 <- data.table(indicador = c("theil_l", "atkinson_1", "theil_t", "atkinson_05"),
                 versao = "R1 (só renda positiva)",
                 estimativa = c(theil_l(U[renda > 0]$renda, U[renda > 0]$P0111),
                                atkinson(U[renda > 0]$renda, U[renda > 0]$P0111, 1),
                                theil_t(U[renda > 0]$renda, U[renda > 0]$P0111),
                                atkinson(U[renda > 0]$renda, U[renda > 0]$P0111, 0.5)),
                 ep = as.numeric(c(SE(tl), SE(a1), SE(ttp), SE(a05p))),
                 metodo_ep = "linearização (convey, D3)")
r1[, `:=`(ic95_inf = estimativa - 1.96 * ep, ic95_sup = estimativa + 1.96 * ep)]
fwrite(r1, file.path(CFG$dir_tabelas, "r4_theil_l_atk1_rs.csv"), bom = TRUE)

cat("OK.", format(difftime(Sys.time(), t0, units = "mins"), digits = 3), "\n")
print(est[particao == "estado"])
