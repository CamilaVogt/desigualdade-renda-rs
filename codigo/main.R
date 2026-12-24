# Índice de Gini da renda domiciliar per capita - Censo Demográfico 2022 (amostra)
# Níveis: Brasil, UF, município e área de ponderação (proxy sub-municipal; o código
# de setor censitário não existe nos microdados de acesso público nem controlado).
#
# Uso (a partir da pasta "Censo 2022"):
#   Rscript -e "source('codigo/main.R', encoding = 'UTF-8')"
#
# Os arquivos originais são lidos diretamente de dentro do zip e nunca alterados.

t_inicio <- Sys.time()
source(file.path("codigo", "R", "funcoes_gini.R"))

# ---------------------------------------------------------------------------
# Configuração
# ---------------------------------------------------------------------------
ARQ_ZIP <- "microdados_censo_amostra_2022_posicional_20260922_152534.zip"
ARQ_LAYOUT <- file.path("Documentacao", "Layout Microdados CD2022 - acesso Controlado.xlsx")
ARQ_MUNICIPIOS <- file.path("dados_auxiliares", "municipios_ibge.csv")
ARQ_POP_OFICIAL <- file.path("dados_auxiliares", "populacao_oficial_uf_2022.csv")
ARQ_GINI_IBGE <- file.path("dados_auxiliares", "gini_ibge_sidra10301.csv")
DIR_SAIDA <- "."
N_MIN <- 30L                          # mínimo de observações para reportar o Gini
CONDICOES_EXCLUIDAS <- c("17", "18", "19")  # pensionista, empregado doméstico e parente
ESPECIE_COLETIVO <- "06"

for (f in c(ARQ_ZIP, ARQ_LAYOUT)) if (!file.exists(f)) stop("Arquivo não encontrado: ", f)

VARS_P <- c("P0020", "P0080", "P0090", "P0100", "P0101", "P0111", "P0130", "P0170")
VARS_D <- c("D0020", "D0100", "D0130", "D0360")
lay_p <- ler_layout(ARQ_LAYOUT, "PESS", VARS_P)
lay_d <- ler_layout(ARQ_LAYOUT, "DOMI", VARS_D)

# ---------------------------------------------------------------------------
# Leitura UF a UF com registro de cada filtro
# ---------------------------------------------------------------------------
lista_dados <- vector("list", length(UFS))
lista_filtros <- vector("list", length(UFS))
lista_pop_total <- vector("list", length(UFS))

for (i in seq_along(UFS)) {
  uf <- UFS[i]
  p <- ler_posicional(ARQ_ZIP, sprintf("%s/Pessoas_%s_controlado.txt", uf, uf), lay_p)
  d <- ler_posicional(ARQ_ZIP, sprintf("%s/Domicilios_%s_controlado.txt", uf, uf), lay_d)
  converter_numericas(p, lay_p, "P0111")
  converter_numericas(d, lay_d, "D0360")
  if (anyDuplicated(d$D0100)) stop("Controle duplicado em Domicilios_", uf)
  if (any(p$P0020 != uf)) stop("UF inesperada em Pessoas_", uf)

  # População total ponderada (todas as pessoas, inclusive coletivos) para validação
  lista_pop_total[[i]] <- p[, .(pop_total_ponderada = sum(P0111), n_pessoas_amostra = .N),
                            by = .(cod_uf = P0020, cod_municipio = P0080)]

  passos <- list()
  registrar <- function(passo, dt) {
    passos[[length(passos) + 1L]] <<- data.table(
      cod_uf = uf, passo = passo, n_registros = nrow(dt), pop_ponderada = sum(dt$P0111))
  }
  registrar("0_pessoas_lidas", p)

  p <- p[P0130 != ESPECIE_COLETIVO]
  registrar("1_excl_domicilio_coletivo", p)

  p <- p[!P0170 %chin% CONDICOES_EXCLUIDAS]
  registrar("2_excl_pensionista_empregado_domestico_parente", p)

  p <- merge(p, d[, .(D0100, D0360)], by.x = "P0100", by.y = "D0100", all.x = FALSE)
  registrar("3_excl_sem_registro_de_domicilio", p)

  p <- p[!is.na(D0360)]
  registrar("4_excl_renda_domiciliar_pc_ausente", p)

  n_zero <- p[D0360 == 0, .(n = .N, w = sum(P0111))]
  passos[[length(passos) + 1L]] <- data.table(
    cod_uf = uf, passo = "info_pessoas_em_domicilios_renda_zero",
    n_registros = n_zero$n, pop_ponderada = n_zero$w)

  lista_filtros[[i]] <- rbindlist(passos)
  lista_dados[[i]] <- p[, .(
    cod_uf = P0020,
    cod_municipio = P0080,
    cod_area_ponderacao = P0090,
    id_dom = paste0(P0020, P0100),
    peso = P0111,
    renda = D0360,
    especie = P0130
  )]
  cat(sprintf("UF %s: %d pessoas no universo de análise\n", uf, nrow(lista_dados[[i]])))
  rm(p, d); invisible(gc())
}

dados <- rbindlist(lista_dados); rm(lista_dados); invisible(gc())
filtros <- rbindlist(lista_filtros)
pop_total <- rbindlist(lista_pop_total)

# Consistência: a AP pertence ao município (os 7 primeiros dígitos da AP são o município)
n_inconsistentes <- dados[substr(cod_area_ponderacao, 1, 7) != cod_municipio, .N]
if (n_inconsistentes > 0) warning(n_inconsistentes, " registros com AP fora do município")

# ---------------------------------------------------------------------------
# Log de filtros (por UF e Brasil)
# ---------------------------------------------------------------------------
filtros_br <- filtros[, .(cod_uf = "BR", n_registros = sum(n_registros),
                          pop_ponderada = sum(pop_ponderada)), by = passo]
filtros <- rbind(filtros, filtros_br[, names(filtros), with = FALSE])
filtros[!startsWith(passo, "info"), `:=`(
  removidos = shift(n_registros, type = "lag") - n_registros,
  pop_removida = shift(pop_ponderada, type = "lag") - pop_ponderada
), by = cod_uf]
fwrite(filtros, file.path(DIR_SAIDA, "log_filtros.csv"), bom = TRUE)

# ---------------------------------------------------------------------------
# Cálculo do Gini por nível
# ---------------------------------------------------------------------------
cat("Calculando Gini...\n")
g_br <- resumir_gini(dados, by = NULL, n_min = N_MIN)
g_br <- cbind(data.table(cod_pais = "76", nome = "Brasil"), g_br)

g_uf <- resumir_gini(dados, by = "cod_uf", n_min = N_MIN)
g_uf <- merge(NOMES_UF, g_uf, by = "cod_uf")

g_mun <- resumir_gini(dados, by = c("cod_uf", "cod_municipio"), n_min = N_MIN)
g_ap <- resumir_gini(dados, by = c("cod_uf", "cod_municipio", "cod_area_ponderacao"),
                     n_min = N_MIN)

if (file.exists(ARQ_MUNICIPIOS)) {
  mun <- fread(ARQ_MUNICIPIOS, colClasses = "character", encoding = "UTF-8")
  g_mun <- merge(mun[, .(cod_municipio, nome_municipio)], g_mun, by = "cod_municipio",
                 all.y = TRUE)
  g_ap <- merge(mun[, .(cod_municipio, nome_municipio)], g_ap, by = "cod_municipio",
                all.y = TRUE)
} else {
  warning("Arquivo de nomes de municípios ausente; rode codigo/baixar_nomes_municipios.R")
  g_mun[, nome_municipio := NA_character_]
  g_ap[, nome_municipio := NA_character_]
}
g_mun <- merge(NOMES_UF[, .(cod_uf, sigla_uf)], g_mun, by = "cod_uf")
g_ap <- merge(NOMES_UF[, .(cod_uf, sigla_uf)], g_ap, by = "cod_uf")
setcolorder(g_mun, c("cod_uf", "sigla_uf", "cod_municipio", "nome_municipio"))
setcolorder(g_ap, c("cod_uf", "sigla_uf", "cod_municipio", "nome_municipio",
                    "cod_area_ponderacao"))
setorder(g_mun, cod_municipio)
setorder(g_ap, cod_area_ponderacao)

arred <- function(dt) {
  for (v in c("gini", "gini_sem_zero", "prop_renda_zero")) set(dt, j = v, value = round(dt[[v]], 5))
  for (v in c("pop_ponderada", "renda_media_pc", "renda_mediana_pc"))
    set(dt, j = v, value = round(dt[[v]], 2))
  dt
}
fwrite(arred(g_br), file.path(DIR_SAIDA, "gini_brasil.csv"), bom = TRUE)
fwrite(arred(g_uf), file.path(DIR_SAIDA, "gini_uf.csv"), bom = TRUE)
fwrite(arred(g_mun), file.path(DIR_SAIDA, "gini_municipio.csv"), bom = TRUE)
fwrite(arred(g_ap), file.path(DIR_SAIDA, "gini_area_ponderacao.csv"), bom = TRUE)

# ---------------------------------------------------------------------------
# Validação: soma dos pesos x população oficial
# ---------------------------------------------------------------------------
pop_uf <- pop_total[, .(pop_total_ponderada = sum(pop_total_ponderada),
                        n_pessoas_amostra = sum(n_pessoas_amostra)), by = cod_uf]
pop_uf <- merge(NOMES_UF[, .(cod_uf, sigla_uf)], pop_uf, by = "cod_uf")
if (file.exists(ARQ_POP_OFICIAL)) {
  of <- fread(ARQ_POP_OFICIAL, colClasses = c(cod_uf = "character"))
  pop_uf <- merge(pop_uf, of[, .(cod_uf, pop_oficial)], by = "cod_uf", all.x = TRUE)
} else {
  pop_uf[, pop_oficial := NA_real_]
}
pop_uf <- rbind(pop_uf, pop_uf[, .(cod_uf = "BR", sigla_uf = "BR",
                                   pop_total_ponderada = sum(pop_total_ponderada),
                                   n_pessoas_amostra = sum(n_pessoas_amostra),
                                   pop_oficial = sum(pop_oficial))])
pop_uf[, `:=`(diferenca = round(pop_total_ponderada - pop_oficial, 2),
              pop_total_ponderada = round(pop_total_ponderada, 2))]
fwrite(pop_uf, file.path(DIR_SAIDA, "validacao_populacao.csv"), bom = TRUE)

# ---------------------------------------------------------------------------
# Validação: Gini x IBGE (SIDRA 10301, universo = domicílios particulares
# PERMANENTES; por isso calculamos também a versão sem domicílios improvisados)
# ---------------------------------------------------------------------------
perm <- dados[especie == "01"]
comp <- rbind(
  data.table(cod = "BR", gini_permanentes = gini_ponderado(perm$renda, perm$peso)),
  perm[, .(gini_permanentes = gini_ponderado(renda, peso)), by = .(cod = cod_uf)]
)
comp <- merge(rbind(g_br[, .(cod = "BR", gini_principal = gini)],
                    g_uf[, .(cod = cod_uf, gini_principal = gini)]), comp, by = "cod")
if (file.exists(ARQ_GINI_IBGE)) {
  ref <- fread(ARQ_GINI_IBGE, colClasses = c(cod = "character"), encoding = "UTF-8")
  comp <- merge(ref, comp, by = "cod", all.y = TRUE)
  comp[, `:=`(dif_principal_ibge = round(gini_principal - gini_ibge, 4),
              dif_permanentes_ibge = round(gini_permanentes - gini_ibge, 4))]
}
comp[, `:=`(gini_principal = round(gini_principal, 4),
            gini_permanentes = round(gini_permanentes, 4))]
setorder(comp, cod)
fwrite(comp, file.path(DIR_SAIDA, "validacao_gini_ibge.csv"), bom = TRUE)
rm(perm)

# ---------------------------------------------------------------------------
# Resumo no console
# ---------------------------------------------------------------------------
cat("\n================ RESUMO ================\n")
cat(sprintf("Gini Brasil: %.4f (excluindo renda zero: %.4f)\n", g_br$gini, g_br$gini_sem_zero))
cat(sprintf("Pessoas na amostra analisada: %s | população ponderada: %s\n",
            format(g_br$n_obs, big.mark = ".", decimal.mark = ","), format(round(g_br$pop_ponderada), big.mark = ".", decimal.mark = ",")))
setorder(g_uf, -gini)
cat("\n5 UFs mais desiguais:\n"); print(g_uf[1:5, .(sigla_uf, gini = round(gini, 4))])
cat("\n5 UFs menos desiguais:\n"); print(g_uf[.N:(.N - 4), .(sigla_uf, gini = round(gini, 4))])
for (nm in c("g_uf", "g_mun", "g_ap")) {
  g <- get(nm)
  cat(sprintf("\n%s: %d unidades, %d com Gini NA\n", nm, nrow(g), sum(is.na(g$gini))))
  if (any(!is.na(g$motivo_na))) print(g[!is.na(motivo_na), .N, by = motivo_na])
}
cat(sprintf("\nTempo total: %.1f min\n", as.numeric(difftime(Sys.time(), t_inicio, units = "mins"))))
