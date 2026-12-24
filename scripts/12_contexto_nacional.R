# Fase 4 — Contexto nacional (D09, D10): Gini de todas as UFs e do Brasil no universo D10
# (domicílios particulares PERMANENTES, sem as condições 17 a 19), com EP pelo desenho D3.
# Regressão: com a definição da análise nacional (permanentes + improvisados) o resultado deve
# reproduzir outputs/tabelas/nac_gini_uf.csv (arredondado a 5 casas).
# Lê os 27 arquivos de pessoas e domicílios do zip de acesso controlado (somente leitura), com as
# funções de leitura de codigo/R/funcoes_gini.R (análise nacional, só leitura).
#
# Saídas: outputs/tabelas/r4_uf_d10.csv, r4_brasil_d10.csv, r4_chk_uf_nacional.csv
# Rodar da raiz:  Rscript -e "source('scripts/12_contexto_nacional.R', encoding = 'UTF-8')"  (~30-60 min)

source("scripts/00_config.R", encoding = "UTF-8")
suppressPackageStartupMessages({
  library(data.table); library(survey); library(convey)
  pkgload::load_all(".", quiet = TRUE)
})
amb <- new.env(); sys.source(file.path("codigo", "R", "funcoes_gini.R"), envir = amb)
t0 <- Sys.time()

lay_p <- amb$ler_layout(CFG$layout_controlado, "PESS", c("P0020", "P0090", "P0100", "P0111", "P0130", "P0170"))
lay_d <- amb$ler_layout(CFG$layout_controlado, "DOMI", c("D0100", "D0090", "D0111", "D0360"))

uf_res <- list(); brasil <- list()
for (uf in amb$UFS) {
  p <- amb$ler_posicional(CFG$zip_controlado, sprintf("%s/Pessoas_%s_controlado.txt", uf, uf), lay_p)
  d <- amb$ler_posicional(CFG$zip_controlado, sprintf("%s/Domicilios_%s_controlado.txt", uf, uf), lay_d)
  amb$converter_numericas(p, lay_p, "P0111"); amb$converter_numericas(d, lay_d, c("D0111", "D0360"))
  fpc <- d[, .(N_dom_ap = sum(D0111)), by = .(P0090 = D0090)]
  p <- merge(p, d[, .(D0100, D0360)], by.x = "P0100", by.y = "D0100", all.x = TRUE)
  p <- merge(p, fpc, by = "P0090", all.x = TRUE)
  eleg <- !p$P0170 %chin% c("17", "18", "19") & !is.na(p$D0360)
  p[, `:=`(u_d10 = P0130 == "01" & eleg, u_nac = P0130 != "06" & eleg)]
  p[, renda0 := fifelse(u_nac, D0360, 0)]
  des <- desenho_censo(p)
  des$variables$dom_tmp <- p$u_d10
  g <- svygini(~renda0, subset(des, dom_tmp))
  u <- p[u_d10 == TRUE]; un <- p[u_nac == TRUE]
  uf_res[[uf]] <- data.table(cod_uf = uf, n_pessoas = nrow(u), n_domicilios = uniqueN(u$P0100),
    t(indicadores_resumo(u$D0360, u$P0111, decimos = FALSE)),
    gini_convey = unname(coef(g)), ep_gini = as.numeric(SE(g)),
    gini_definicao_nacional = gini_ponderado(un$D0360, un$P0111), n_definicao_nacional = nrow(un))
  # para o Brasil: só o universo D10, com identificadores compactos
  brasil[[uf]] <- u[, .(y = D0360, w = P0111, dom = paste0(uf, P0100), ap = P0090)]
  cat(uf, nrow(u), format(Sys.time(), "%H:%M"), "\n")
  rm(p, d, des, u, un); invisible(gc())
}
ufs <- rbindlist(uf_res)
ufs <- merge(amb$NOMES_UF, ufs, by = "cod_uf")
ufs[, `:=`(ic95_inf_gini = gini - 1.96 * ep_gini, ic95_sup_gini = gini + 1.96 * ep_gini)]
setorder(ufs, -gini); ufs[, posicao_gini_desc := seq_len(.N)]
ufs[, eh_rs := cod_uf == "43"]
# quantas UFs têm Gini estatisticamente diferente do RS (ICs não se sobrepõem)
rs <- ufs[eh_rs == TRUE]
ufs[, comparacao_rs := fifelse(eh_rs, "RS", fifelse(ic95_inf_gini > rs$ic95_sup_gini, "acima do RS",
                         fifelse(ic95_sup_gini < rs$ic95_inf_gini, "abaixo do RS", "ICs se sobrepõem")))]
fwrite(ufs, file.path(CFG$dir_tabelas, "r4_uf_d10.csv"), bom = TRUE)

# ---- regressão contra a análise nacional (D09)
nac <- fread(file.path(CFG$dir_tabelas, "nac_gini_uf.csv"), colClasses = c(cod_uf = "character"))
chk <- merge(ufs[, .(cod_uf, gini_definicao_nacional, n_definicao_nacional)], nac[, .(cod_uf, gini_nac = gini, n_obs)], by = "cod_uf")
chk[, `:=`(dif = round(gini_definicao_nacional, 5) - gini_nac, dif_n = n_definicao_nacional - n_obs)]
chk[, aprovado := abs(dif) < 1e-9 & dif_n == 0]
fwrite(chk, file.path(CFG$dir_tabelas, "r4_chk_uf_nacional.csv"), bom = TRUE)
cat("Regressão UF (definição nacional):", sum(chk$aprovado), "de", nrow(chk), "aprovadas\n")

# ---- Brasil (D10): estimativa pontual + EP por linearização no desenho D3 completo
br <- rbindlist(brasil); rm(brasil); invisible(gc())
pt <- indicadores_resumo(br$y, br$w, decimos = FALSE)
# EP do Brasil: linearização própria (ep_gini_linearizado, testada contra o convey), domicílio
# como unidade primária e AP como estrato, sem fpc (conservador). O svygini do convey sobre os
# 21 milhões de registros não terminou em mais de 80 minutos (D23).
ep_br <- ep_gini_linearizado(br$y, br$w, br$dom, br$ap)$ep
brt <- data.table(nome = "Brasil", n_pessoas = nrow(br), n_domicilios = uniqueN(br$dom), t(pt),
                  ep_gini = ep_br, metodo_ep = "linearização própria (ep_gini_linearizado), domicílio e AP, sem fpc, universo D10")
brt[, `:=`(ic95_inf_gini = gini - 1.96 * ep_gini, ic95_sup_gini = gini + 1.96 * ep_gini)]
fwrite(brt, file.path(CFG$dir_tabelas, "r4_brasil_d10.csv"), bom = TRUE)
cat("OK.", format(difftime(Sys.time(), t0, units = "mins"), digits = 3), "\n")
print(brt); print(ufs[, .(sigla_uf, gini, ep_gini, posicao_gini_desc, comparacao_rs)])
