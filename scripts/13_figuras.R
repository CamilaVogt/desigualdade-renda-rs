# Fase 4 — Figuras. Lê SOMENTE tabelas agregadas de outputs/tabelas/ (nunca microdados).
# Paletas seguras para daltonismo: Okabe-Ito (categorias) e viridis (contínuas).
# Títulos com a conclusão; números dos títulos e do texto alternativo vêm das tabelas.
#
# Saídas: outputs/figuras/fig*.png e outputs/figuras/texto_alternativo.csv
# Rodar da raiz:  Rscript -e "source('scripts/13_figuras.R', encoding = 'UTF-8')"

source("scripts/00_config.R", encoding = "UTF-8")
suppressPackageStartupMessages({
  library(data.table); library(ggplot2); library(sf); library(scales); library(patchwork)
})
TAB <- function(x) fread(file.path(CFG$dir_tabelas, x), encoding = "UTF-8")
FIG <- function(x) file.path(CFG$dir_figuras, x)
OKABE <- c("#E69F00", "#56B4E9", "#009E73", "#F0E442", "#0072B2", "#D55E00", "#CC79A7", "#000000")
FONTE <- "Fonte: IBGE, Censo Demográfico 2022, amostra (microdados de acesso controlado). Elaboração própria."
FONTE_MAPA <- paste(FONTE, "Malha municipal: IBGE 2022 (pacote geobr).")
num <- function(x, d = 1) formatC(x, format = "f", digits = d, big.mark = ".", decimal.mark = ",")
pct <- function(x, d = 1) paste0(num(100 * x, d), "%")
lab_num <- label_number(big.mark = ".", decimal.mark = ",")
lab_dec <- label_number(decimal.mark = ",", accuracy = 0.01)
tema <- theme_minimal(base_size = 11) +
  theme(plot.title = element_text(face = "bold", size = 12), plot.title.position = "plot",
        plot.caption = element_text(size = 7.5, colour = "grey30", hjust = 0),
        plot.caption.position = "plot", panel.grid.minor = element_blank())
theme_set(tema)
alt <- list()
salvar <- function(p, arq, texto_alt, w = 8, h = 5) {
  # quebra o título conforme a largura da figura
  if (!is.null(p$labels$title)) p$labels$title <- stringr::str_wrap(p$labels$title, width = floor(w * 9.5))
  ggsave(FIG(arq), p, width = w, height = h, dpi = 200, bg = "white")
  alt[[length(alt) + 1L]] <<- data.table(arquivo = arq, texto_alternativo = texto_alt)
}

est <- TAB("r4_estimativas_rs.csv")
rs <- est[particao == "estado"]
v <- function(ind, d = est[particao == "estado"]) d[indicador == ind, estimativa]
g_rs <- v("gini")

# ---- 1. Lorenz
lor <- TAB("r4_lorenz_rs.csv")
p10 <- v("parcela_10_mais_ricos"); p40 <- v("parcela_40_mais_pobres")
t1 <- sprintf("Os 10%% mais ricos ficam com %s da renda; os 40%% mais pobres, com %s", pct(p10), pct(p40))
p <- ggplot(lor, aes(p, L)) +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = "grey50") +
  geom_ribbon(aes(ymin = L, ymax = p), fill = OKABE[2], alpha = 0.25) +
  geom_line(colour = OKABE[5], linewidth = 1) +
  annotate("text", x = 0.62, y = 0.68, label = "igualdade perfeita", angle = 38, size = 3.2, colour = "grey40") +
  annotate("text", x = 0.82, y = 0.18, label = paste0("Gini = ", num(g_rs, 3)), size = 3.8, colour = OKABE[5]) +
  scale_x_continuous(labels = label_percent(decimal.mark = ","), expand = c(0, 0)) +
  scale_y_continuous(labels = label_percent(decimal.mark = ","), expand = c(0, 0)) +
  coord_equal() +
  labs(title = t1, x = "População acumulada, da menor para a maior renda",
       y = "Renda acumulada", subtitle = "Curva de Lorenz da renda domiciliar per capita, Rio Grande do Sul, 2022",
       caption = FONTE)
salvar(p, "fig01_lorenz_rs.png", sprintf(paste(
  "Curva de Lorenz da renda domiciliar per capita no Rio Grande do Sul em 2022. A curva fica abaixo da",
  "diagonal de igualdade; o Gini é %s. Os 40%% mais pobres recebem %s da renda e os 10%% mais ricos, %s."),
  num(g_rs, 3), pct(p40), pct(p10)), w = 6.5, h = 6.5)

# ---- 2. Décimos
dec <- rs[indicador %like% "^d[0-9]{2}$"][, decimo := as.integer(sub("d", "", indicador))]
t2 <- sprintf("O décimo mais rico recebe %s vezes a renda do décimo mais pobre",
              num(dec[decimo == 10, estimativa] / dec[decimo == 1, estimativa], 0))
p <- ggplot(dec, aes(factor(decimo), estimativa)) +
  geom_col(fill = OKABE[5], width = 0.75) +
  geom_errorbar(aes(ymin = ic95_inf, ymax = ic95_sup), width = 0.25, colour = "grey30") +
  geom_text(aes(label = pct(estimativa)), vjust = -0.9, size = 3) +
  scale_y_continuous(labels = label_percent(decimal.mark = ","), expand = expansion(mult = c(0, 0.08))) +
  labs(title = t2, subtitle = "Parcela da renda total de cada décimo da população (1 = 10% mais pobres), com IC 95%",
       x = "Décimo da população", y = "Parcela da renda", caption = FONTE)
salvar(p, "fig02_decimos_rs.png", sprintf(paste(
  "Gráfico de barras com a parcela da renda de cada décimo da população do RS. O primeiro décimo recebe %s",
  "e o décimo mais rico, %s."), pct(dec[decimo == 1, estimativa]), pct(dec[decimo == 10, estimativa])))

# ---- 3 e 4. Recortes (Gini e renda média)
ROT <- c(sexo = "Sexo", sexo_responsavel = "Sexo do responsável pelo domicílio", cor_raca = "Cor ou raça", faixa_etaria = "Idade", escolaridade = "Escolaridade (25 anos ou mais)",
         situacao = "Situação do domicílio")
rec <- est[particao %in% names(ROT) & classificacao != "suprimir"]
rec[, grupo_rotulo := factor(ROT[particao], levels = ROT)]
rec[, categoria_r := sub("^[0-9] (?=[[:upper:]])", "", categoria, perl = TRUE)]
rec[, ord := frank(list(particao, categoria))]
rec[, categoria_r := factor(categoria_r, levels = unique(categoria_r[order(-ord)]))]
graf_rec <- function(ind, titulo, xlab, ref = NULL, fmt = function(x) num(x, 2)) {
  d <- rec[indicador == ind]
  ggplot(d, aes(estimativa, categoria_r)) +
    { if (!is.null(ref)) geom_vline(xintercept = ref, linetype = "dashed", colour = "grey50") } +
    geom_errorbar(orientation = "y", aes(xmin = ic95_inf, xmax = ic95_sup), width = 0.25, colour = "grey40") +
    geom_point(aes(shape = classificacao), size = 2.6, colour = OKABE[6], fill = OKABE[6]) +
    scale_shape_manual(values = c(normal = 21, cautela = 1), name = NULL,
                       labels = c(normal = "estimativa", cautela = "use com cautela")) +
    facet_grid(grupo_rotulo ~ ., scales = "free_y", space = "free_y", switch = "y") +
    theme(strip.placement = "outside", strip.text.y.left = element_text(angle = 0, face = "bold", hjust = 1),
          legend.position = "bottom") +
    labs(title = titulo, x = xlab, y = NULL, caption = FONTE)
}
gm <- rec[indicador == "media"]
esc <- gm[particao == "escolaridade"]
rg <- rec[indicador == "gini" & classificacao == "normal"][order(estimativa)]
t3 <- sprintf("Dentro dos grupos, o Gini vai de %s (%s) a %s (%s)",
              num(rg[1, estimativa], 2), tolower(rg[1, as.character(categoria_r)]),
              num(rg[.N, estimativa], 2), tolower(rg[.N, as.character(categoria_r)]))
p <- graf_rec("gini", t3, "Índice de Gini (IC 95%; linha tracejada = RS)", ref = g_rs) + scale_x_continuous(labels = lab_dec) +
  labs(subtitle = "Gini da renda domiciliar per capita dentro de cada grupo, RS, 2022")
salvar(p, "fig03_recortes_gini.png", paste(
  "Gráfico de pontos com intervalos de confiança do Gini dentro de cada grupo de sexo, sexo do responsável pelo domicílio, cor ou raça, idade,",
  "escolaridade e situação do domicílio, comparado à linha do Gini do RS,", num(g_rs, 3), "."), h = 7)
t4 <- sprintf("Quem tem superior completo vive com renda per capita %s vezes maior que quem não completou o fundamental",
              num(esc[categoria %like% "^4", estimativa] / esc[categoria %like% "^1", estimativa], 1))
p <- graf_rec("media", t4, "Renda domiciliar per capita média, R$ por mês (IC 95%)", ref = v("media")) +
  scale_x_continuous(labels = lab_num) +
  labs(subtitle = "Média por grupo, RS, 2022 (linha tracejada = média do RS)")
salvar(p, "fig04_recortes_media.png", paste(
  "Gráfico de pontos com a renda domiciliar per capita média por grupo. A média do RS é R$", num(v("media"), 0),
  "; a de quem tem superior completo (25 anos ou mais) é R$", num(esc[categoria %like% "^4", estimativa], 0),
  "e a de quem não tem instrução ou tem fundamental incompleto, R$", num(esc[categoria %like% "^1", estimativa], 0), "."), h = 7)

# ---- 5 e 6. Mapas municipais
mun <- TAB("r4_municipios.csv")
malha <- st_read("dados_auxiliares/geo/municipios_rs_2022.gpkg", quiet = TRUE)
malha$codigo <- as.integer(malha$code_muni)
mm <- merge(malha, mun, by = "codigo")
cau <- st_point_on_surface(st_geometry(mm[mm$classe_gini == "cautela", ])) |> suppressWarnings()
n_acima <- mun[comparacao_rs == "acima do RS", .N]; n_abaixo <- mun[comparacao_rs == "abaixo do RS", .N]
t5 <- sprintf("%d dos %d municípios são menos desiguais que o estado como um todo", n_abaixo, nrow(mun))
p <- ggplot(mm) + geom_sf(aes(fill = gini), colour = "white", linewidth = 0.05) +
  geom_sf(data = cau, shape = 4, size = 0.9, colour = "black") +
  scale_fill_viridis_c(option = "magma", direction = -1, name = "Gini", labels = label_number(decimal.mark = ",", accuracy = 0.01)) +
  labs(title = t5, subtitle = "Gini da renda domiciliar per capita por município, 2022 (× = use com cautela)",
       caption = FONTE_MAPA) + theme_void(base_size = 11) +
  theme(plot.title = element_text(face = "bold", size = 12), plot.caption = element_text(size = 7, hjust = 0))
salvar(p, "fig05_mapa_gini_municipios.png", sprintf(paste(
  "Mapa dos 497 municípios do RS coloridos pelo Gini (de %s a %s). %d municípios têm Gini abaixo do",
  "estadual, %d acima e os demais não diferem estatisticamente."), num(min(mun$gini), 2), num(max(mun$gini), 2),
  n_abaixo, n_acima), w = 7.5, h = 7)
mm$comparacao_rs <- factor(mm$comparacao_rs, levels = c("abaixo do RS", "não difere do RS", "acima do RS"))
p <- ggplot(mm) + geom_sf(aes(fill = comparacao_rs), colour = "white", linewidth = 0.05) +
  scale_fill_manual(values = c("abaixo do RS" = OKABE[2], "não difere do RS" = "grey80", "acima do RS" = OKABE[6]),
                    name = "Gini do município") +
  labs(title = sprintf("Só %d municípios têm Gini estatisticamente acima do estadual (%s)", n_acima, num(g_rs, 3)),
       subtitle = "Comparação pelo IC 95% do Gini municipal, 2022", caption = FONTE_MAPA) +
  theme_void(base_size = 11) + theme(plot.title = element_text(face = "bold", size = 12),
                                     plot.caption = element_text(size = 7, hjust = 0), legend.position = "bottom")
salvar(p, "fig06_mapa_comparacao_rs.png", sprintf(paste(
  "Mapa dos municípios classificados em abaixo do RS (%d), sem diferença estatística (%d) e acima do RS (%d),",
  "pelo intervalo de confiança do Gini."), n_abaixo, mun[comparacao_rs == "não difere do RS", .N], n_acima), w = 7.5, h = 7)

# ---- 7 e 8. COREDEs
cor_ <- est[particao == "corede" & indicador == "gini"][order(estimativa)]
cor_[, categoria := factor(categoria, levels = categoria)]
t7 <- sprintf("O Gini dos COREDEs vai de %s (%s) a %s (%s)", num(cor_[1, estimativa], 2), cor_[1, categoria],
              num(cor_[.N, estimativa], 2), cor_[.N, categoria])
p <- ggplot(cor_, aes(estimativa, categoria)) + geom_vline(xintercept = g_rs, linetype = "dashed", colour = "grey50") +
  geom_errorbar(orientation = "y", aes(xmin = ic95_inf, xmax = ic95_sup), width = 0.3, colour = "grey40") +
  geom_point(colour = OKABE[5], size = 2.3) +
  labs(title = t7, subtitle = "Gini por COREDE com IC 95% (linha tracejada = RS), 2022",
       x = "Índice de Gini", y = NULL, caption = paste(FONTE, "COREDEs: IEDE-RS/SEPLAG (CC BY-NC 4.0).")) +
  scale_x_continuous(labels = lab_dec)
salvar(p, "fig07_coredes_gini.png", paste("Gráfico de pontos com o Gini dos 28 COREDEs e seus intervalos de confiança.", t7, "."), h = 7)
cg <- st_read("dados_auxiliares/geo/coredes_iede.geojson", quiet = TRUE)
cg <- merge(cg, est[particao == "corede" & indicador == "gini", .(nome_corede = categoria, gini = estimativa)], by = "nome_corede")
p <- ggplot(cg) + geom_sf(aes(fill = gini), colour = "white", linewidth = 0.2) +
  scale_fill_viridis_c(option = "magma", direction = -1, name = "Gini", labels = label_number(decimal.mark = ",", accuracy = 0.01)) +
  labs(title = t7, subtitle = "Gini da renda domiciliar per capita por COREDE, 2022",
       caption = paste(FONTE, "Polígonos dos COREDEs: IEDE-RS/SEPLAG (CC BY-NC 4.0).")) +
  theme_void(base_size = 11) + theme(plot.title = element_text(face = "bold", size = 12), plot.caption = element_text(size = 7, hjust = 0))
salvar(p, "fig08_mapa_coredes.png", paste("Mapa dos 28 COREDEs coloridos pelo Gini.", t7, "."), w = 7.5, h = 7)

# ---- 9. Decomposição do Theil-T
dc <- TAB("r4_decomposicao_theil.csv")
ROTD <- c(sexo = "Sexo", sexo_responsavel = "Sexo do responsável", cor_raca = "Cor ou raça (5 grupos)", cor_raca_2 = "Branca × preta ou parda",
          faixa_etaria = "Idade (5 faixas)", escolaridade = "Escolaridade (25+, 4 grupos)",
          situacao = "Urbano × rural", rm_poa = "RM de Porto Alegre × demais",
          regiao_intermediaria = "Regiões intermediárias (8)", regiao_imediata = "Regiões imediatas (43)",
          corede = "COREDEs (28)", municipio = "Municípios (497)")
dc <- dc[particao %in% names(ROTD)][, rot := factor(ROTD[particao], levels = rev(ROTD))]
esc_d <- dc[particao == "escolaridade", parcela_entre_t]; mun_d <- dc[particao == "municipio", parcela_entre_t]
t9 <- sprintf("Diferenças entre níveis de escolaridade respondem por %s da desigualdade; entre os 497 municípios, por %s", pct(esc_d, 0), pct(mun_d, 0))
p <- ggplot(dc, aes(parcela_entre_t, rot)) + geom_col(fill = OKABE[3], width = 0.7) +
  geom_errorbar(orientation = "y", aes(xmin = ic95_inf_parcela_entre_t, xmax = ic95_sup_parcela_entre_t), width = 0.25, colour = "grey30") +
  geom_text(aes(x = ic95_sup_parcela_entre_t, label = pct(parcela_entre_t)), hjust = -0.3, size = 3) +
  scale_x_continuous(labels = label_percent(decimal.mark = ","), expand = expansion(mult = c(0, 0.12))) +
  labs(title = t9, subtitle = "Parcela da desigualdade (Theil-T) que é diferença ENTRE os grupos, com IC 95%",
       x = "Parcela entre grupos", y = NULL, caption = FONTE)
salvar(p, "fig09_decomposicao_theil.png", paste(
  "Gráfico de barras com a parcela do Theil-T explicada pelas diferenças entre grupos, para cada forma de agrupar",
  "a população. Escolaridade:", pct(esc_d, 1), "; municípios:", pct(mun_d, 1), "; sexo:", pct(dc[particao == "sexo", parcela_entre_t], 2), "."), h = 6)

# ---- 10. UFs
uf <- TAB("r4_uf_d10.csv"); br <- TAB("r4_brasil_d10.csv")
uf <- uf[order(gini)][, sigla_uf := factor(sigla_uf, levels = sigla_uf)]
pos_rs <- uf[eh_rs == TRUE, posicao_gini_desc]
menores <- uf[comparacao_rs == "abaixo do RS", as.character(sigla_uf)]
t10 <- sprintf("O RS está entre as UFs menos desiguais: só %s tem Gini estatisticamente menor (RS %s; Brasil %s)",
               paste(menores, collapse = " e "), num(uf[eh_rs == TRUE, gini], 3), num(br$gini, 3))
p <- ggplot(uf, aes(gini, sigla_uf)) + geom_vline(xintercept = br$gini, linetype = "dashed", colour = "grey50") +
  geom_errorbar(orientation = "y", aes(xmin = ic95_inf_gini, xmax = ic95_sup_gini), width = 0.3, colour = "grey50") +
  geom_point(aes(colour = eh_rs), size = 2.3) +
  scale_colour_manual(values = c(`FALSE` = "grey35", `TRUE` = OKABE[6]), guide = "none") +
  labs(title = t10, subtitle = "Gini da renda domiciliar per capita por UF, domicílios permanentes, IC 95% (tracejado = Brasil)",
       x = "Índice de Gini", y = NULL, caption = FONTE) + scale_x_continuous(labels = lab_dec)
salvar(p, "fig10_uf_gini.png", paste("Gráfico de pontos com o Gini das 27 UFs e intervalos de confiança; o RS está destacado.", t10, "."), h = 7)

# ---- 11. Sensibilidade
se <- TAB("r4_sensibilidade_estado.csv")
se[, descricao := factor(descricao, levels = rev(descricao))]
amp <- se[, max(gini) - min(gini)]
t11 <- sprintf("As escolhas de definição movem o Gini do RS em no máximo %s (escala de 0 a 1)", num(amp, 3))
p <- ggplot(se, aes(gini, descricao)) + geom_vline(xintercept = se[versao == "principal", gini], linetype = "dashed", colour = "grey50") +
  geom_errorbar(orientation = "y", aes(xmin = ic95_inf_gini, xmax = ic95_sup_gini), width = 0.25, colour = "grey40") +
  geom_point(aes(colour = versao == "principal"), size = 2.5) +
  scale_colour_manual(values = c(`FALSE` = OKABE[5], `TRUE` = OKABE[6]), guide = "none") +
  labs(title = t11, subtitle = "Gini do RS em cada versão de robustez, IC 95% (tracejado = versão principal)",
       x = "Índice de Gini", y = NULL, caption = FONTE) + scale_x_continuous(labels = label_number(decimal.mark = ",", accuracy = 0.001))
salvar(p, "fig11_sensibilidade.png", paste("Gráfico de pontos com o Gini do RS em oito versões de definição.", t11, "."), h = 5)

# ---- 12. Correlações municipais
co <- TAB("r4_correlacoes_municipais.csv")
sel <- co[order(-abs(spearman))][1:4, variavel]
dl <- melt(mun[classe_gini != "suprimir", c("gini", sel), with = FALSE], id.vars = "gini", variable.factor = FALSE)
dl <- merge(dl, co[, .(variable = variavel, descricao, spearman, pearson, n_municipios)], by = "variable")
dl[, painel := sprintf("%s\nSpearman %s · Pearson %s · n = %d", descricao, num(spearman, 2), num(pearson, 2), n_municipios)]
p <- ggplot(dl, aes(value, gini)) + geom_point(alpha = 0.45, size = 1.2, colour = OKABE[5]) +
  geom_smooth(method = "lm", se = TRUE, colour = OKABE[6], linewidth = 0.8, formula = y ~ x) +
  facet_wrap(~painel, scales = "free_x") +
  labs(title = with(co[order(-abs(spearman))][1:2], sprintf("O Gini municipal se associa mais a %s (Spearman %s) e a %s (%s)",
         tolower(descricao[1]), num(spearman[1], 2), tolower(descricao[2]), num(spearman[2], 2))),
       subtitle = "Gini municipal × características do município (as 4 correlações mais fortes; associação, não causa)",
       x = NULL, y = "Gini", caption = FONTE) + theme(strip.text = element_text(size = 8.5)) +
  scale_y_continuous(labels = lab_dec) + scale_x_continuous(labels = label_number(decimal.mark = ",", big.mark = "."))
salvar(p, "fig12_correlacoes_municipais.png", paste(
  "Quatro gráficos de dispersão do Gini municipal contra características dos municípios, com as correlações de",
  "Spearman e Pearson e n = ", co$n_municipios[1], "municípios. Correlações:",
  paste(sprintf("%s: %s", co[variavel %in% sel, descricao], num(co[variavel %in% sel, spearman], 2)), collapse = "; "), "."), w = 9, h = 7)

# ---- 13. Trabalho
tr <- TAB("r4_trabalho_estimativas.csv")
trs <- tr[particao %in% c("sexo", "cor_raca_2", "escolaridade") & indicador == "media" & classificacao != "suprimir"]
trs[, categoria_r := sub("^[0-9] (?=[[:upper:]])", "", categoria, perl = TRUE)]
trs[, rot := factor(c(sexo = "Sexo", cor_raca_2 = "Cor ou raça", escolaridade = "Escolaridade (25+)")[particao],
                    levels = c("Sexo", "Cor ou raça", "Escolaridade (25+)"))]
rm_ <- tr[particao == "sexo" & indicador == "media"]
rz_sexo <- rm_[categoria == "Mulheres", estimativa] / rm_[categoria == "Homens", estimativa]
rc_ <- tr[particao == "cor_raca_2" & indicador == "media"]
rz_cor <- rc_[categoria == "Preta ou parda", estimativa] / rc_[categoria == "Branca", estimativa]
t13 <- sprintf("Mulheres ganham %s e pretos ou pardos %s da renda média do trabalho de homens e brancos",
               pct(rz_sexo, 0), pct(rz_cor, 0))
p <- ggplot(trs, aes(estimativa, reorder(categoria_r, estimativa))) +
  geom_errorbar(orientation = "y", aes(xmin = ic95_inf, xmax = ic95_sup), width = 0.25, colour = "grey40") +
  geom_point(colour = OKABE[1], size = 2.6) + facet_grid(rot ~ ., scales = "free_y", space = "free_y", switch = "y") +
  scale_x_continuous(labels = lab_num) +
  theme(strip.placement = "outside", strip.text.y.left = element_text(angle = 0, face = "bold", hjust = 1)) +
  labs(title = t13, subtitle = "Rendimento médio habitual de todos os trabalhos, ocupados de 14 anos ou mais, RS, 2022 (IC 95%)",
       x = "R$ por mês", y = NULL, caption = FONTE)
salvar(p, "fig13_trabalho_media.png", paste("Gráfico de pontos com o rendimento médio do trabalho por sexo, cor ou raça e escolaridade.", t13, "."), h = 5.5)

fwrite(rbindlist(alt), FIG("texto_alternativo.csv"), bom = TRUE)
cat("OK:", length(alt), "figuras\n")
