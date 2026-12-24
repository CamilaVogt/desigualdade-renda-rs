# Fase 1 — Diagnóstico de qualidade dos microdados do RS (UF 43).
# Lê os Parquet de data/processed/ e grava SOMENTE AGREGADOS em outputs/tabelas/
# (prefixo q1_) e o relatório docs/qualidade_dados.md.
# A única saída com valores individuais (top 10 de renda, sem identificadores)
# vai para data/processed/, que nunca é publicada.
#
# Uso: Rscript -e "source('scripts/02_qualidade_dados.R', encoding = 'UTF-8')"

source(file.path("scripts", "00_config.R"), encoding = "UTF-8")
suppressPackageStartupMessages({
  library(data.table)
  library(arrow)
  library(openxlsx)
  library(knitr)
})

p <- as.data.table(read_parquet(file.path(CFG$dir_processed, "pessoas_43.parquet")))
d <- as.data.table(read_parquet(file.path(CFG$dir_processed, "domicilios_43.parquet")))
log_conv <- fread(file.path(CFG$dir_processed, "log_conversao.csv"))

salvar <- function(dt, nome) fwrite(dt, file.path(CFG$dir_tabelas, paste0("q1_", nome, ".csv")), bom = TRUE)
fmt <- function(x, d = 0) formatC(x, format = "f", digits = d, big.mark = ".", decimal.mark = ",")
pct <- function(x, d = 2) paste0(fmt(100 * x, d), "%")
tab <- function(dt, ...) paste(kable(dt, format = "pipe", ...), collapse = "\n")

# ---------------------------------------------------------------------------
# 1. Dimensões e desenho amostral
# ---------------------------------------------------------------------------
lay_p <- as.data.table(read.xlsx(CFG$layout_controlado, "PESS", colNames = FALSE, startRow = 3))[, 1:2]
lay_d <- as.data.table(read.xlsx(CFG$layout_controlado, "DOMI", colNames = FALSE, startRow = 3))[, 1:2]
setnames(lay_p, c("var", "nome")); setnames(lay_d, c("var", "nome"))
padrao_desenho <- "\\bestrat|\\bconglomer|fra[cç][aã]o amostral|r[eé]plica|\\bpsu\\b|\\bupa\\b"
vars_desenho <- rbind(lay_p, lay_d)[grepl(padrao_desenho, nome, ignore.case = TRUE)]
vars_peso <- rbind(lay_p, lay_d)[grepl("peso", nome, ignore.case = TRUE)]

pesos_ap <- d[, .(n_dom = .N, peso_min = min(D0111), peso_max = max(D0111),
                  n_pesos_distintos = uniqueN(D0111)), by = D0090]
desenho <- data.table(
  item = c("Variáveis de estrato/conglomerado/fração/réplica no layout",
           "Variáveis de peso no layout controlado",
           "Áreas de ponderação (AP) no RS",
           "APs com peso constante entre domicílios",
           "Peso de domicílio: mínimo / mediana / máximo",
           "Pessoas com peso diferente do peso do seu domicílio"),
  valor = c(if (nrow(vars_desenho)) paste(vars_desenho$var, collapse = ", ") else "nenhuma",
            paste(sprintf("%s (%s)", vars_peso$var, trimws(vars_peso$nome)), collapse = "; "),
            fmt(nrow(pesos_ap)),
            fmt(sum(pesos_ap$n_pesos_distintos == 1)),
            paste(fmt(min(d$D0111), 3), fmt(median(d$D0111), 3), fmt(max(d$D0111), 3), sep = " / "),
            NA_character_)
)

# ---------------------------------------------------------------------------
# 2. Duplicatas e consistência pessoas x domicílios
# ---------------------------------------------------------------------------
pw <- merge(p[, .(P0100, P0111)], d[, .(D0100, D0111)], by.x = "P0100", by.y = "D0100")
desenho[6, valor := fmt(pw[abs(P0111 - D0111) > 1e-9, .N])]

npes <- p[, .(n_pessoas = .N, n_eleg = sum(!P0170 %chin% c("17", "18", "19")),
              soma_p1110_eleg = sum(fifelse(P0170 %chin% c("17", "18", "19"), 0, fcoalesce(P1110, 0)))),
          by = P0100]
dc <- merge(d[, .(D0100, D0130, D0150, D0350, D0360)], npes, by.x = "D0100", by.y = "P0100", all = TRUE)
part <- dc[D0130 %chin% c("01", "05")]
consist <- data.table(
  verificacao = c(
    "Domicílios (registros)", "Pessoas (registros)",
    "Domicílios duplicados (D0100)", "Pessoas duplicadas (P0100 + P0101)",
    "Registros de pessoa idênticos em todas as colunas",
    "Pessoas sem registro de domicílio", "Domicílios sem nenhuma pessoa",
    "Domicílios em que D0150 ≠ nº de registros de pessoa",
    "Particulares: D0350 ≠ soma de P1110 dos elegíveis (tolerância R$ 1)",
    "Particulares: D0360 ≠ D0350 / nº de elegíveis (tolerância R$ 0,01)",
    "Particulares com D0360 ausente", "Coletivos com D0360 preenchido"),
  n = c(
    nrow(d), nrow(p),
    sum(duplicated(d$D0100)), sum(duplicated(p, by = c("P0100", "P0101"))),
    sum(duplicated(p)),
    dc[is.na(D0130), .N], dc[is.na(n_pessoas), .N],
    dc[!is.na(n_pessoas) & !is.na(D0150) & D0150 != n_pessoas, .N],
    part[abs(D0350 - soma_p1110_eleg) > 1, .N],
    part[n_eleg > 0 & abs(D0360 - D0350 / n_eleg) > 0.01 + 1e-9, .N],
    part[is.na(D0360), .N], dc[D0130 == "06" & !is.na(D0360), .N])
)

# Coletivos: quem tem renda domiciliar preenchida?
colet <- merge(p[P0130 == "06", .(P0100, P0170)], d[D0130 == "06", .(D0100, D0150, tem_renda = !is.na(D0360))],
               by.x = "P0100", by.y = "D0100")
colet_resumo <- colet[, .(unidades = uniqueN(P0100), pessoas = .N,
                          pessoas_condicao_20 = sum(P0170 == "20")), by = .(tem_renda_domiciliar = tem_renda)]
salvar(colet_resumo, "coletivos_renda")

# Composição da renda individual e ocupados sem valor de rendimento do trabalho
comp <- p[!is.na(P1110), .(n = .N, p1110_igual_soma = mean(abs(P1110 - fcoalesce(P1080, 0) - fcoalesce(P1100, 0)) < 1))]
ocup <- p[P0960 == "1", .(n_ocupados = .N, sem_P1080 = sum(is.na(P1080)),
                         sem_P1080_P1070_outra_forma = sum(is.na(P1080) & P1070 %chin% "2"),
                         sem_P1080_P1070_branco = sum(is.na(P1080) & is.na(P1070)))]
p1090 <- p[, .(P1090_nao_com_valor = sum(P1090 %chin% "2" & P1100 > 0, na.rm = TRUE),
               P1090_sim_valor_zero = sum(P1090 %chin% "1" & P1100 == 0, na.rm = TRUE))]

# ---------------------------------------------------------------------------
# 3. Missing e códigos especiais
# ---------------------------------------------------------------------------
# (a) proporção de branco (NA) em TODAS as variáveis
miss_all <- rbind(
  data.table(registro = "Pessoas", var = names(p), prop_branco = sapply(p, function(x) mean(is.na(x)))),
  data.table(registro = "Domicílios", var = names(d), prop_branco = sapply(d, function(x) mean(is.na(x))))
)
miss_all <- merge(miss_all, rbind(lay_p, lay_d)[, .(var, nome = trimws(sub("\n.*", "", nome)))],
                  by = "var", all.x = TRUE, sort = FALSE)
salvar(miss_all, "missing_todas_variaveis")

# (b) variáveis-chave: branco, códigos de ignorado (conforme o dicionário) e imputação
chave <- list(
  list("P0150", "Sexo (com ignorado)", "9"),
  list("P0160", "Sexo", character(0)),
  list("P0180", "Idade, categoria", "99"),
  list("P0181", "Idade, número", character(0)),
  list("P0210", "Cor ou raça", "9"),
  list("P0760", "Nível de instrução", c("8", "9", "901", "902", "903", "911", "912", "913", "914")),
  list("P0770", "Nível de instrução (compatível 2010)", "5"),
  list("P0140", "Situação do domicílio", character(0)),
  list("P0170", "Condição no domicílio", character(0)),
  list("P0950", "Ocupada (14+)", character(0)),
  list("P0990", "Posição na ocupação", "99"),
  list("P1040", "Grupo ocupacional", character(0)),
  list("P1070", "Tipo de rendimento do trabalho", character(0)),
  list("P1080", "Rendimento habitual de todos os trabalhos", character(0)),
  list("P1090", "Existência de rendimento de outras fontes", "9"),
  list("P1100", "Rendimento de outras fontes", character(0)),
  list("P1110", "Rendimento de todas as fontes", character(0))
)
miss_chave <- rbindlist(lapply(chave, function(k) {
  x <- p[[k[[1]]]]
  imp <- paste0("M", k[[1]])
  data.table(var = k[[1]], descricao = k[[2]],
             prop_branco = mean(is.na(x)),
             codigos_especiais = if (length(k[[3]])) paste(k[[3]], collapse = ", ") else "—",
             prop_codigo_especial = if (length(k[[3]])) mean(as.character(x) %chin% k[[3]]) else NA_real_,
             prop_imputado = if (imp %in% names(p)) mean(p[[imp]] == "1", na.rm = TRUE) else NA_real_)
}))
miss_dom <- rbindlist(lapply(c("D0150", "D0350", "D0360"), function(v)
  data.table(var = v, prop_branco = mean(is.na(d[[v]])),
             prop_branco_particulares = mean(is.na(d[D0130 != "06"][[v]])))))
salvar(miss_chave, "missing_variaveis_chave")

# Branco de renda x idade (verifica a regra "Branco: menores de 10 anos")
branco_idade <- p[, .(n = .N,
                      p1080_branco = mean(is.na(P1080)), p1100_branco = mean(is.na(P1100)),
                      p1110_branco = mean(is.na(P1110)), p1110_zero = mean(P1110 == 0, na.rm = TRUE)),
                  by = .(faixa = fifelse(P0181 < 10, "0 a 9 anos", "10 anos ou mais"))][order(faixa)]
salvar(branco_idade, "renda_branco_por_idade")

# Distribuições de categorias-chave (contagem amostral e população ponderada)
freq <- function(v) p[, .(n_amostra = .N, pop_ponderada = round(sum(P0111))), by = .(codigo = get(v))][
  order(codigo)][, variavel := v][]
freqs <- rbindlist(lapply(c("P0130", "P0170", "P0150", "P0210", "P0760", "P0140", "P0950"), freq))
setcolorder(freqs, "variavel")
salvar(freqs, "frequencias_categorias")

# ---------------------------------------------------------------------------
# 4. Renda: negativos, zeros, percentis altos (ponderados e não ponderados)
# ---------------------------------------------------------------------------
quantil_pond <- function(x, w, probs) {
  o <- order(x); x <- x[o]; w <- w[o]; cw <- cumsum(w) / sum(w)
  sapply(probs, function(q) x[which(cw >= q - 1e-12)[1]])
}
probs <- c(0.5, 0.9, 0.95, 0.99, 0.995, 0.999, 0.9999)
rendas <- list(
  P1080 = p[!is.na(P1080), .(x = P1080, w = P0111)],
  P1100 = p[!is.na(P1100), .(x = P1100, w = P0111)],
  P1110 = p[!is.na(P1110), .(x = P1110, w = P0111)],
  D0350 = d[!is.na(D0350), .(x = D0350, w = D0111)],
  D0360_pessoas = merge(p[!P0170 %chin% c("17", "18", "19"), .(P0100, w = P0111)],
                        d[!is.na(D0360), .(D0100, x = D0360)], by.x = "P0100", by.y = "D0100")[, .(x, w)]
)
perc <- rbindlist(lapply(names(rendas), function(v) {
  r <- rendas[[v]]
  qp <- quantil_pond(r$x, r$w, probs)
  data.table(variavel = v, n_validos = nrow(r), n_negativos = sum(r$x < 0),
             prop_zero_pond = sum(r$w[r$x == 0]) / sum(r$w),
             p50 = qp[1], p90 = qp[2], p95 = qp[3], p99 = qp[4], p99_5 = qp[5],
             p99_9 = qp[6], p99_99 = qp[7], maximo = max(r$x),
             n_acima_p99_9 = sum(r$x > qp[6]),
             parcela_renda_top1 = sum((r$x * r$w)[r$x > qp[4]]) / sum(r$x * r$w))
}))
salvar(perc, "renda_percentis_altos")

# Valores mais frequentes da renda de todas as fontes (amontoamento em valores redondos)
top_valores <- p[!is.na(P1110) & P1110 > 0, .N, by = P1110][order(-N)][1:10]
salvar(top_valores, "p1110_valores_mais_frequentes")

# Top 10 individuais: SÓ em data/processed (nível individual, não publicável), sem identificadores
top10 <- rbindlist(lapply(c("P1080", "P1100", "P1110"), function(v)
  data.table(variavel = v, posicao = 1:10, valor = sort(p[[v]], decreasing = TRUE)[1:10])))
top10 <- rbind(top10, data.table(variavel = "D0360", posicao = 1:10,
                                 valor = sort(d$D0360, decreasing = TRUE)[1:10]))
fwrite(top10, file.path(CFG$dir_processed, "NAO_PUBLICAR_top10_rendas.csv"), bom = TRUE)

# ---------------------------------------------------------------------------
# 5. Geografia: menor unidade e amostra por município
# ---------------------------------------------------------------------------
mun_nomes <- fread(file.path("dados_auxiliares", "municipios_ibge.csv"), colClasses = "character",
                   encoding = "UTF-8")[cod_uf == "43", .(cod_municipio, nome_municipio)]
amostra_mun <- merge(
  p[, .(n_pessoas_amostra = .N, pop_ponderada = round(sum(P0111)), n_ap = uniqueN(P0090)),
    by = .(cod_municipio = P0080)],
  d[, .(n_domicilios_amostra = .N), by = .(cod_municipio = D0080)], by = "cod_municipio")
amostra_mun <- merge(mun_nomes, amostra_mun, by = "cod_municipio", all.y = TRUE)
amostra_mun[, fracao_amostral_pessoas := n_pessoas_amostra / pop_ponderada]
setorder(amostra_mun, n_pessoas_amostra)
salvar(amostra_mun, "amostra_por_municipio")
mun_sem_nome <- amostra_mun[is.na(nome_municipio), .N]
dist_mun <- amostra_mun[, as.list(quantile(n_pessoas_amostra, c(0, .1, .25, .5, .75, .9, 1)))]
dist_dom <- amostra_mun[, as.list(quantile(n_domicilios_amostra, c(0, .1, .25, .5, .75, .9, 1)))]
dist_mun <- rbind(cbind(unidade = "pessoas", dist_mun), cbind(unidade = "domicílios", dist_dom))
amostra_ap <- p[, .(n_pessoas = .N), by = P0090]
mun_uma_ap <- amostra_mun[n_ap == 1, .N]

# ---------------------------------------------------------------------------
# 6. Relatório
# ---------------------------------------------------------------------------
L <- c(
  "# Relatório de qualidade dos dados — Censo 2022, amostra, Rio Grande do Sul",
  "",
  sprintf("*Gerado por `scripts/02_qualidade_dados.R` em %s. Todos os números abaixo vêm do código.*",
          format(Sys.time(), "%d/%m/%Y %H:%M")),
  "",
  "Fonte: microdados da amostra do Censo Demográfico 2022, **acesso controlado** (arquivos posicionais).",
  "Somente agregados aparecem neste documento.",
  "",
  "## 1. Conversão para Parquet",
  "",
  tab(log_conv[, .(arquivo_origem, arquivo_destino, n_variaveis, linhas_lidas,
                   linhas_largura_diferente, linhas_mantidas_uf43, blocos, tamanho_parquet_mb)]),
  "",
  "Os arquivos do zip controlado já vêm separados por UF. Por isso, as linhas lidas são iguais às mantidas.",
  "",
  "## 2. Desenho amostral e pesos",
  "",
  tab(desenho),
  "",
  "Busca no layout por estrato, conglomerado, fração amostral, réplica, PSU e UPA (palavras inteiras).",
  "",
  paste("**Não há variáveis de estrato, conglomerado, fração amostral nem pesos replicados** nos",
        "microdados. Segundo o dicionário, o peso resulta de calibração dentro de cada área de",
        "ponderação. A AP é, portanto, a candidata natural a estrato (ver a proposta na Fase 2)."),
  "",
  "## 3. Duplicatas e consistência pessoas × domicílios",
  "",
  tab(data.table(verificacao = consist$verificacao, n = fmt(consist$n))),
  "",
  "### 3.1 Domicílios coletivos",
  "",
  tab(colet_resumo),
  "",
  paste("O dicionário diz \"Branco: para Domicílios Coletivos com Morador\" em D0350/D0360. Nos dados,",
        "o branco vale para as pessoas sós (condição 20), mas as **famílias** que moram em domicílio",
        "coletivo têm renda domiciliar calculada. É preciso decidir se entram no universo (Fase 2)."),
  "",
  "### 3.2 Composição da renda individual",
  "",
  sprintf("- P1110 = P1080 + P1100 (tolerância R$ 1) em %s dos %s registros com P1110 preenchido.",
          pct(comp$p1110_igual_soma), fmt(comp$n)),
  sprintf("- Ocupados (P0960 = 1): %s; sem valor em P1080: %s (%s), dos quais %s recebem só \"outra forma\" (P1070 = 2) e %s têm P1070 em branco.",
          fmt(ocup$n_ocupados), fmt(ocup$sem_P1080), pct(ocup$sem_P1080 / ocup$n_ocupados),
          fmt(ocup$sem_P1080_P1070_outra_forma), fmt(ocup$sem_P1080_P1070_branco)),
  sprintf("- Coerência P1090 × P1100: \"não\" com valor > 0 = %s; \"sim\" com valor 0 = %s.",
          fmt(p1090$P1090_nao_com_valor), fmt(p1090$P1090_sim_valor_zero)),
  "",
  "## 4. Missing e códigos especiais",
  "",
  "### 4.1 Variáveis-chave de pessoas",
  "",
  tab(miss_chave[, .(var, descricao, branco = pct(prop_branco), codigos_especiais,
                     codigo_especial = fifelse(is.na(prop_codigo_especial), "—", pct(prop_codigo_especial)),
                     imputado = fifelse(is.na(prop_imputado), "sem marca", pct(prop_imputado)))]),
  "",
  paste("O \"branco\" tem significado definido no dicionário (por exemplo, \"não se aplica\" para",
        "menores de 10 anos nas variáveis de rendimento) e **não** equivale a falta de resposta."),
  "A tabela completa, com todas as variáveis, está em `outputs/tabelas/q1_missing_todas_variaveis.csv`.",
  "",
  "### 4.2 Variáveis de renda do domicílio",
  "",
  tab(miss_dom[, .(var, branco_total = pct(prop_branco), branco_em_particulares = pct(prop_branco_particulares))]),
  "",
  "### 4.3 Branco nas variáveis de renda, por idade",
  "",
  tab(branco_idade[, .(faixa, n = fmt(n), P1080_branco = pct(p1080_branco), P1100_branco = pct(p1100_branco),
                       P1110_branco = pct(p1110_branco), P1110_igual_a_zero = pct(p1110_zero))]),
  "",
  "## 5. Valores extremos de renda (nada foi removido)",
  "",
  "Percentis **ponderados** pelo peso amostral, em R$ correntes mensais.",
  "",
  tab(perc[, .(variavel, n_validos = fmt(n_validos), negativos = fmt(n_negativos),
               zeros_pond = pct(prop_zero_pond), p50 = fmt(p50), p90 = fmt(p90), p99 = fmt(p99),
               p99_9 = fmt(p99_9), p99_99 = fmt(p99_99), maximo = fmt(maximo),
               n_acima_p99_9 = fmt(n_acima_p99_9), parcela_top1 = pct(parcela_renda_top1, 1))]),
  "",
  paste("`D0360_pessoas` é a renda domiciliar per capita atribuída a cada morador elegível de domicílio",
        "particular. Os 10 maiores valores individuais de cada variável ficam **apenas** em",
        "`data/processed/NAO_PUBLICAR_top10_rendas.csv`, sem identificadores, por serem dados de nível individual."),
  "",
  "Valores mais frequentes de P1110 (concentração em valores redondos e no salário mínimo):",
  "",
  tab(top_valores[, .(P1110 = fmt(P1110), n_registros = fmt(N))]),
  "",
  "## 6. Geografia",
  "",
  paste("A **menor unidade geográfica disponível é a área de ponderação** (P0090). O código de setor",
        "censitário (P0099) consta do dicionário, mas **não está** no layout de acesso controlado",
        "(apenas P0120, a situação do setor)."),
  "",
  sprintf("- Municípios do RS na amostra: %s (sem nome na tabela do IBGE: %s)", fmt(nrow(amostra_mun)), fmt(mun_sem_nome)),
  sprintf("- Áreas de ponderação: %s; pessoas por AP: mín. %s, mediana %s, máx. %s",
          fmt(nrow(amostra_ap)), fmt(min(amostra_ap$n_pessoas)), fmt(median(amostra_ap$n_pessoas)),
          fmt(max(amostra_ap$n_pessoas))),
  sprintf("- Municípios formados por uma única AP: %s (neles, AP = município)", fmt(mun_uma_ap)),
  "",
  "Distribuição dos registros amostrais por município:",
  "",
  tab(dist_mun, digits = 0),
  "",
  "Os 10 municípios com menos registros amostrais:",
  "",
  tab(amostra_mun[1:10, .(cod_municipio, nome_municipio, n_pessoas_amostra = fmt(n_pessoas_amostra),
                          n_domicilios_amostra = fmt(n_domicilios_amostra), pop_ponderada = fmt(pop_ponderada),
                          fracao_amostral = pct(fracao_amostral_pessoas, 1))]),
  "",
  "A tabela completa está em `outputs/tabelas/q1_amostra_por_municipio.csv`."
)
writeLines(enc2utf8(L), file.path(CFG$dir_docs, "qualidade_dados.md"), useBytes = TRUE)
cat("docs/qualidade_dados.md gerado\n")
