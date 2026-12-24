# Fase 4 — Relatório de resultados gerado por código (todos os números vêm das tabelas).
# Reúne os indicadores principais e as evidências usadas para classificar os achados em
# robustos e frágeis.
#
# Saídas: docs/resultados_fase4.md, outputs/tabelas/r4_evidencias_achados.csv
# Rodar da raiz:  Rscript -e "source('scripts/14_relatorio_fase4.R', encoding = 'UTF-8')"

source("scripts/00_config.R", encoding = "UTF-8")
suppressPackageStartupMessages({ library(data.table); library(knitr) })
TAB <- function(x) fread(file.path(CFG$dir_tabelas, x), encoding = "UTF-8")
num <- function(x, d = 3) formatC(x, format = "f", digits = d, big.mark = ".", decimal.mark = ",")
pct <- function(x, d = 1) paste0(num(100 * x, d), "%")
ic <- function(a, b, d = 3) paste0("[", num(a, d), "; ", num(b, d), "]")
kt <- function(x) paste(kable(x, format = "pipe"), collapse = "\n")

est <- TAB("r4_estimativas_rs.csv"); rs <- est[particao == "estado"]
g <- function(ind, d = rs) d[indicador == ind]
mun <- TAB("r4_municipios.csv"); ap <- TAB("r4_ap.csv"); mcor <- TAB("r4_municipios_cor.csv")
msr <- TAB("r4_municipios_sexo_responsavel.csv")
uf <- TAB("r4_uf_d10.csv"); br <- TAB("r4_brasil_d10.csv"); chk <- TAB("r4_chk_uf_nacional.csv")
dec <- TAB("r4_decomposicao_theil.csv"); sen <- TAB("r4_sensibilidade_estado.csv")
senm <- TAB("r4_sensibilidade_municipios.csv"); det <- TAB("r4_sensibilidade_municipios_detalhe.csv")
corr <- TAB("r4_correlacoes_municipais.csv"); tr <- TAB("r4_trabalho_estimativas.csv")
trr <- TAB("r4_trabalho_robustez.csv"); r1 <- TAB("r4_theil_l_atk1_rs.csv")

# ---- 1. Panorama
IND <- c(gini = "Gini", theil_t = "Theil-T", atkinson_05 = "Atkinson (ε = 0,5)", s80_s20 = "S80/S20",
         palma = "Palma", parcela_10_mais_ricos = "Parcela dos 10% mais ricos",
         parcela_40_mais_pobres = "Parcela dos 40% mais pobres", parcela_1_mais_ricos = "Parcela do 1% mais rico",
         media = "Renda per capita média (R$)", mediana = "Renda per capita mediana (R$)")
pan <- rs[indicador %in% names(IND)][, .(Indicador = IND[indicador],
  Estimativa = fifelse(indicador %in% c("media", "mediana"), num(estimativa, 0), num(estimativa, 3)),
  `IC 95%` = fifelse(indicador %in% c("media", "mediana"), ic(ic95_inf, ic95_sup, 0), ic(ic95_inf, ic95_sup, 3)),
  `Método do EP` = metodo_ep, Classe = classificacao)][match(IND, Indicador)]
pan_r1 <- r1[, .(Indicador = c(theil_l = "Theil-L", atkinson_1 = "Atkinson (ε = 1)", theil_t = "Theil-T",
                               atkinson_05 = "Atkinson (ε = 0,5)")[indicador],
                 Versão = versao, Estimativa = num(estimativa, 3), `IC 95%` = ic(ic95_inf, ic95_sup))]

# ---- 2. Território
reg <- function(pt) est[particao == pt & indicador == "gini"][order(-estimativa)]
ri <- reg("regiao_intermediaria"); co <- reg("corede"); rm <- reg("rm_poa")
mun_cls <- mun[, .N, by = .(classe_gini)]; mun_cmp <- mun[, .N, by = comparacao_rs]
top <- mun[order(-gini)][1:10, .(Município = nome_municipio, COREDE = nome_corede, Gini = num(gini), `IC 95%` = ic(ic95_inf_gini, ic95_sup_gini), Classe = classe_gini)]
bot <- mun[order(gini)][1:10, .(Município = nome_municipio, COREDE = nome_corede, Gini = num(gini), `IC 95%` = ic(ic95_inf_gini, ic95_sup_gini), Classe = classe_gini)]

# ---- 3. Recortes
ROT <- c("sexo", "sexo_responsavel", "cor_raca", "cor_raca_2", "faixa_etaria", "escolaridade", "situacao")
rec <- est[particao %in% ROT & indicador %in% c("gini", "media")]
rec_t <- dcast(rec, particao + categoria + n_pessoas ~ indicador, value.var = c("estimativa", "ic95_inf", "ic95_sup", "classificacao"))
rec_t <- rec_t[, .(Recorte = particao, Grupo = categoria, `n amostra` = num(n_pessoas, 0),
  Gini = fifelse(classificacao_gini == "suprimir", "suprimido", num(estimativa_gini)),
  `IC Gini` = ic(ic95_inf_gini, ic95_sup_gini),
  `Média (R$)` = fifelse(classificacao_media == "suprimir", "suprimido", num(estimativa_media, 0)),
  `IC média` = ic(ic95_inf_media, ic95_sup_media, 0))][order(match(Recorte, ROT))]
m_ <- function(pt, ct) est[particao == pt & categoria == ct & indicador == "media", estimativa]
razao_cor <- m_("cor_raca_2", "Branca") / m_("cor_raca_2", "Preta ou parda")
razao_esc <- m_("escolaridade", "4 Superior completo") / m_("escolaridade", "1 Sem instrução ou fundamental incompleto")
razao_sexo <- m_("sexo", "Homens") / m_("sexo", "Mulheres")
razao_sresp <- m_("sexo_responsavel", "Responsável homem") / m_("sexo_responsavel", "Responsável mulher")

# IC das razões por bootstrap (réplicas agregadas)
reps <- fread(file.path(CFG$dir_processed, "NAO_PUBLICAR_replicas_bootstrap_rs.csv"))
rz <- function(pt, a, b) {
  x <- dcast(reps[particao == pt & categoria %in% c(a, b), .(replica, categoria, media)], replica ~ categoria, value.var = "media")
  sd(x[[a]] / x[[b]])
}
ep_rcor <- rz("cor_raca_2", "Branca", "Preta ou parda"); ep_rsexo <- rz("sexo", "Homens", "Mulheres")
ep_rsresp <- rz("sexo_responsavel", "Responsável homem", "Responsável mulher")
ep_resc <- rz("escolaridade", "4 Superior completo", "1 Sem instrução ou fundamental incompleto")

# ---- 4. Decomposição
DEC <- c(sexo = "Sexo", sexo_responsavel = "Sexo do responsável", cor_raca = "Cor ou raça (5)", cor_raca_2 = "Branca × preta ou parda", faixa_etaria = "Idade (5)",
         escolaridade = "Escolaridade (25+, 4)", situacao = "Urbano × rural", rm_poa = "RM de POA × demais",
         regiao_intermediaria = "Regiões intermediárias (8)", regiao_imediata = "Regiões imediatas (43)",
         corede = "COREDEs (28)", municipio = "Municípios (497)")
dec_t <- dec[, .(Partição = DEC[particao], Grupos = grupos, `Theil-T total` = num(theil_t_total),
  `Parcela entre (T)` = pct(parcela_entre_t), `IC 95% (T)` = paste0("[", pct(ic95_inf_parcela_entre_t), "; ", pct(ic95_sup_parcela_entre_t), "]"),
  `Parcela entre (L, R1)` = pct(parcela_entre_l_r1))][order(match(Partição, DEC))]

# ---- 5. Sensibilidade
sen_t <- sen[, .(Versão = descricao, `n amostra` = num(n_pessoas, 0), Gini = num(gini), `IC 95%` = ic(ic95_inf_gini, ic95_sup_gini),
  `Dif. Gini` = num(dif_gini, 4), `Dif. em EPs` = num(dif_gini_em_ep, 1), Palma = num(palma, 2), `S80/S20` = num(s80_s20, 2),
  `Média (R$)` = num(media, 0))]
senm_t <- senm[versao != "principal", .(Versão = descricao, `Spearman vs principal` = num(spearman_vs_principal),
  `Dif. abs. média` = num(dif_abs_media, 4), `Dif. abs. máxima` = num(dif_abs_maxima, 3),
  `Municípios com dif. > semi-IC` = municipios_dif_maior_que_semi_ic, `Top 10 mantidos` = top10_mantidos)]
# robustez de "a maioria dos municípios é menos desigual que o estado", por versão
abaixo_v <- merge(det[, .(codigo, versao, gini)], sen[, .(versao, gini_estado = gini)], by = "versao")[
  , .(municipios_abaixo_do_estado = sum(gini < gini_estado)), by = versao]

# ---- 6. Nacional
pos_rs <- uf[eh_rs == TRUE]
n_menores <- uf[gini < pos_rs$gini, .N]
ufs_abaixo <- uf[comparacao_rs == "abaixo do RS", sigla_uf]
ufs_sobrep <- uf[comparacao_rs == "ICs se sobrepõem", sigla_uf]

# ---- 7. Trabalho
trs <- tr[particao == "estado"]
tm <- function(pt, ct, ind = "media") tr[particao == pt & categoria == ct & indicador == ind, estimativa]

# ---- evidências para os achados
ev <- data.table(
  achado = c("gini_rs", "uf_posicao", "escolaridade_entre", "municipios_abaixo", "cor_razao", "sexo_entre", "sexo_responsavel",
             "ranking_municipal", "zeros_municipais", "ap_instavel", "s80_regra"),
  evidencia = c(
    sprintf("Gini %s, IC %s; amplitude entre as 8 versões = %s", num(g("gini")$estimativa), ic(g("gini")$ic95_inf, g("gini")$ic95_sup), num(sen[, max(gini) - min(gini)], 3)),
    sprintf("%d UFs com Gini menor que o RS; ICs se sobrepõem com: %s", n_menores, paste(ufs_sobrep, collapse = ", ")),
    sprintf("Escolaridade: %s entre grupos (T), %s (L, R1); próxima maior: %s", pct(dec[particao == "escolaridade", parcela_entre_t]),
            pct(dec[particao == "escolaridade", parcela_entre_l_r1]), dec[particao != "escolaridade"][which.max(parcela_entre_t), DEC[particao]]),
    sprintf("Municípios abaixo do Gini estadual por versão: %s", paste(sprintf("%s=%d", abaixo_v$versao, abaixo_v$municipios_abaixo_do_estado), collapse = ", ")),
    sprintf("Razão das médias branca / preta ou parda = %s (EP bootstrap %s)", num(razao_cor, 2), num(ep_rcor, 3)),
    sprintf("Parcela entre sexos = %s do Theil-T; razão das médias H/M = %s (EP %s)", pct(dec[particao == "sexo", parcela_entre_t], 2), num(razao_sexo, 3), num(ep_rsexo, 3)),
    sprintf("Responsável homem / responsável mulher: razão das médias = %s (EP %s); parcela entre = %s do Theil-T",
            num(razao_sresp, 3), num(ep_rsresp, 3), pct(dec[particao == "sexo_responsavel", parcela_entre_t], 2)),
    sprintf("Top 10 municipal mantido: R4a %d, R4b %d, R6 %d de 10", senm[versao == "R4a", top10_mantidos], senm[versao == "R4b", top10_mantidos], senm[versao == "R6", top10_mantidos]),
    sprintf("R1 (sem zeros): dif. máx. %s no Gini municipal; %d municípios com dif. > semi-IC", num(senm[versao == "R1", dif_abs_maxima]), senm[versao == "R1", municipios_dif_maior_que_semi_ic]),
    sprintf("APs: %d normais, %d cautela, %d suprimidas de %d", ap[classe_gini == "normal", .N], ap[classe_gini == "cautela", .N], ap[classe_gini == "suprimir", .N], nrow(ap)),
    sprintf("S80/S20 = %s (principal) e %s (R1, sem zeros); convey dá valor diferente (D22)", num(sen[versao == "principal", s80_s20], 2), num(sen[versao == "R1", s80_s20], 2))))
fwrite(ev, file.path(CFG$dir_tabelas, "r4_evidencias_achados.csv"), bom = TRUE)

txt <- c("# Fase 4 — Resultados (gerado por código)", "",
  sprintf("Gerado por `scripts/14_relatorio_fase4.R` em %s a partir de `outputs/tabelas/r4_*.csv`. Universo D10; renda D0360; peso P0111; IC 95%%.", format(Sys.Date(), "%d/%m/%Y")), "",
  "## 1. Panorama do RS", "", kt(pan), "",
  "Índices que não admitem zero (versão R1, só renda positiva, linearização):", "", kt(pan_r1), "",
  "## 2. Contexto nacional (universo D10, domicílios permanentes)", "",
  sprintf("RS: Gini %s, IC %s, %dª maior desigualdade entre as 27 UFs (%d UFs têm Gini menor). Brasil: %s, IC %s.",
          num(pos_rs$gini), ic(pos_rs$ic95_inf_gini, pos_rs$ic95_sup_gini), pos_rs$posicao_gini_desc, n_menores,
          num(br$gini), ic(br$ic95_inf_gini, br$ic95_sup_gini)),
  sprintf("UFs estatisticamente menos desiguais que o RS: %s. UFs cujo IC se sobrepõe ao do RS: %s.",
          if (length(ufs_abaixo)) paste(ufs_abaixo, collapse = ", ") else "nenhuma", paste(ufs_sobrep, collapse = ", ")),
  sprintf("Regressão com a análise nacional (definição com improvisados): %d de %d UFs idênticas.", sum(chk$aprovado), nrow(chk)), "",
  "## 3. Território", "",
  sprintf("Municípios por classe de divulgação do Gini: %s. Comparação com o Gini estadual: %s.",
          paste(sprintf("%s %d", mun_cls$classe_gini, mun_cls$N), collapse = ", "), paste(sprintf("%s %d", mun_cmp$comparacao_rs, mun_cmp$N), collapse = ", ")),
  sprintf("Regiões intermediárias: de %s (%s) a %s (%s). COREDEs: de %s (%s) a %s (%s). RM de Porto Alegre %s × demais %s.",
          num(ri[.N, estimativa]), ri[.N, categoria], num(ri[1, estimativa]), ri[1, categoria],
          num(co[.N, estimativa]), co[.N, categoria], num(co[1, estimativa]), co[1, categoria],
          num(rm[categoria == "RM de Porto Alegre", estimativa]), num(rm[categoria == "Demais municípios", estimativa])), "",
  "10 municípios com maior Gini:", "", kt(top), "", "10 municípios com menor Gini:", "", kt(bot), "",
  sprintf("Municípios × cor ou raça (Gini): %s.", paste(mcor[, .N, by = .(grupo, classe_gini)][, sprintf("%s/%s %d", grupo, classe_gini, N)], collapse = "; ")), "",
  sprintf("Municípios × sexo do responsável (Gini): %s. Razão das médias responsável homem / mulher (municípios com as duas médias publicáveis, n = %d): mediana %s; acima de 1 em %d.",
          paste(msr[, .N, by = .(grupo, classe_gini)][, sprintf("%s/%s %d", grupo, classe_gini, N)], collapse = "; "),
          uniqueN(msr[!is.na(razao_media_resp_homem_mulher), codigo]),
          num(median(unique(msr[, .(codigo, razao_media_resp_homem_mulher)])$razao_media_resp_homem_mulher, na.rm = TRUE), 2),
          uniqueN(msr[razao_media_resp_homem_mulher > 1, codigo])), "",
  "## 4. Recortes (renda domiciliar per capita da pessoa)", "", kt(rec_t), "",
  sprintf("Razões de médias (EP bootstrap): branca / preta ou parda %s (%s); homens / mulheres %s (%s); responsável homem / responsável mulher %s (%s); superior completo / sem instrução ou fundamental incompleto %s (%s).",
          num(razao_cor, 2), num(ep_rcor, 3), num(razao_sexo, 3), num(ep_rsexo, 3), num(razao_sresp, 3), num(ep_rsresp, 3), num(razao_esc, 2), num(ep_resc, 3)), "",
  "## 5. Decomposição do Theil (entre e dentro)", "", kt(dec_t), "",
  "## 6. Correlações municipais (Gini × características; n = municípios publicáveis; associação ecológica)", "",
  kt(corr[, .(Variável = descricao, n = n_municipios, Pearson = num(pearson, 2), `IC Pearson` = ic(pearson_ic95_inf, pearson_ic95_sup, 2),
              `p (Pearson)` = formatC(pearson_p, format = "g", digits = 2, decimal.mark = ","), Spearman = num(spearman, 2),
              `p (Spearman)` = formatC(spearman_p, format = "g", digits = 2, decimal.mark = ","))]), "",
  "## 7. Sensibilidade", "", "Estado:", "", kt(sen_t), "", "Municípios (Gini por versão × principal):", "", kt(senm_t), "",
  sprintf("Municípios com Gini (estimativa pontual) abaixo do Gini estadual da mesma versão: %s. Pelo IC 95%%, na versão principal, são %d.", paste(sprintf("%s %d", abaixo_v$versao, abaixo_v$municipios_abaixo_do_estado), collapse = "; "), mun[comparacao_rs == "abaixo do RS", .N]), "",
  "## 8. Medida secundária: rendimento do trabalho (ocupados 14+)", "",
  sprintf("Gini %s, IC %s; média R$ %s; mediana R$ %s; Palma %s.", num(g("gini", trs)$estimativa), ic(g("gini", trs)$ic95_inf, g("gini", trs)$ic95_sup),
          num(g("media", trs)$estimativa, 0), num(g("mediana", trs)$estimativa, 0), num(g("palma", trs)$estimativa, 2)),
  sprintf("Razões de médias: mulheres / homens %s; preta ou parda / branca %s.", num(tm("sexo", "Mulheres") / tm("sexo", "Homens"), 2),
          num(tm("cor_raca_2", "Preta ou parda") / tm("cor_raca_2", "Branca"), 2)), "",
  kt(trr[, .(Versão = versao, `n amostra` = num(n_pessoas, 0), Gini = num(gini), `IC 95%` = ic(ic95_inf_gini, ic95_sup_gini), `Dif.` = num(dif_gini_vs_principal, 4), `Média (R$)` = num(media, 0))]), "",
  "## 9. Evidências para os achados robustos e frágeis", "", kt(ev))
writeLines(enc2utf8(txt), file.path(CFG$dir_docs, "resultados_fase4.md"), useBytes = TRUE)
cat("OK\n")
