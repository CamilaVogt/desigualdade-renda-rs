# Funções para leitura dos microdados da amostra do Censo 2022 (acesso controlado,
# arquivos posicionais) e cálculo do índice de Gini ponderado.
suppressPackageStartupMessages({
  library(data.table)
  library(openxlsx)
  library(vroom)
})

UFS <- c("11", "12", "13", "14", "15", "16", "17", "21", "22", "23", "24", "25", "26",
         "27", "28", "29", "31", "32", "33", "35", "41", "42", "43", "50", "51", "52", "53")

NOMES_UF <- data.table(
  cod_uf = UFS,
  sigla_uf = c("RO", "AC", "AM", "RR", "PA", "AP", "TO", "MA", "PI", "CE", "RN", "PB", "PE",
               "AL", "SE", "BA", "MG", "ES", "RJ", "SP", "PR", "SC", "RS", "MS", "MT", "GO", "DF"),
  nome_uf = c("Rondônia", "Acre", "Amazonas", "Roraima", "Pará", "Amapá", "Tocantins",
              "Maranhão", "Piauí", "Ceará", "Rio Grande do Norte", "Paraíba", "Pernambuco",
              "Alagoas", "Sergipe", "Bahia", "Minas Gerais", "Espírito Santo", "Rio de Janeiro",
              "São Paulo", "Paraná", "Santa Catarina", "Rio Grande do Sul",
              "Mato Grosso do Sul", "Mato Grosso", "Goiás", "Distrito Federal")
)

# ---------------------------------------------------------------------------
# Leitura
# ---------------------------------------------------------------------------

#' Lê do layout oficial (xlsx) as posições das variáveis pedidas.
#' @param sheet "PESS" ou "DOMI"
ler_layout <- function(arquivo_layout, sheet, vars) {
  d <- as.data.table(read.xlsx(arquivo_layout, sheet, colNames = FALSE, startRow = 3))
  setnames(d, 1:7, c("var", "nome", "ini", "fim", "int", "dec", "tipo"))
  d <- d[var %in% vars, .(var, ini = as.integer(ini), fim = as.integer(fim),
                          dec = as.integer(dec))]
  faltando <- setdiff(vars, d$var)
  if (length(faltando)) stop("Variáveis ausentes no layout ", sheet, ": ",
                             paste(faltando, collapse = ", "))
  d[match(vars, var)]
}

#' Lê um arquivo posicional de dentro do zip, só com as colunas do layout `lay`.
#' Todas as colunas são lidas como texto; a conversão numérica (com decimais
#' implícitos) é feita por `converter_numericas()`.
ler_posicional <- function(arquivo_zip, arquivo_interno, lay) {
  con <- unz(arquivo_zip, arquivo_interno)
  dt <- vroom_fwf(
    con,
    col_positions = fwf_positions(lay$ini, lay$fim, lay$var),
    col_types = cols(.default = col_character()),
    trim_ws = TRUE, na = character(), progress = FALSE, altrep = FALSE
  )
  setDT(dt)
  dt
}

#' Converte colunas numéricas com casas decimais implícitas. Campos em branco -> NA.
converter_numericas <- function(dt, lay, vars) {
  for (v in vars) {
    dec <- lay[var == v, dec]
    x <- dt[[v]]
    x[x == ""] <- NA_character_
    set(dt, j = v, value = as.numeric(x) / 10^dec)
  }
  invisible(dt)
}

# ---------------------------------------------------------------------------
# Estatísticas ponderadas
# ---------------------------------------------------------------------------

#' Índice de Gini ponderado pela curva de Lorenz (integração trapezoidal).
#'
#' Ordena por renda, acumula população (p) e renda (L) ponderadas e calcula
#' G = 1 - sum_i (p_i - p_{i-1}) (L_i + L_{i-1}).
#' Empates não afetam o resultado (a curva é linear dentro do bloco empatado).
#'
#' @return NA se não houver observações, se a soma de pesos ou de renda for
#'   zero, ou se houver renda negativa/NA.
gini_ponderado <- function(x, w = rep(1, length(x))) {
  if (length(x) != length(w)) stop("x e w com tamanhos diferentes")
  if (length(x) == 0L || anyNA(x) || anyNA(w)) return(NA_real_)
  if (any(x < 0) || any(w < 0)) return(NA_real_)
  o <- order(x)
  x <- x[o]; w <- w[o]
  W <- sum(w)
  Y <- sum(w * x)
  if (W <= 0 || Y <= 0) return(NA_real_)
  p <- cumsum(w) / W
  L <- cumsum(w * x) / Y
  dp <- diff(c(0, p))
  Lprev <- c(0, L[-length(L)])
  1 - sum(dp * (L + Lprev))
}

#' Mediana ponderada: menor valor x tal que a fração acumulada de peso >= 0,5.
mediana_ponderada <- function(x, w) {
  if (length(x) == 0L) return(NA_real_)
  o <- order(x)
  x <- x[o]; w <- w[o]
  cw <- cumsum(w) / sum(w)
  x[which(cw >= 0.5 - 1e-12)[1L]]
}

#' Resumo por unidade territorial.
#' @param dt data.table com colunas `renda` (domiciliar per capita) e `peso`
#' @param by colunas de agrupamento (character(0) para o total)
#' @param n_min nº mínimo de observações não ponderadas para reportar o Gini
resumir_gini <- function(dt, by, n_min = 30L) {
  res <- dt[, {
    pos <- renda > 0
    list(
      n_obs = .N,
      n_domicilios = uniqueN(id_dom),
      pop_ponderada = sum(peso),
      renda_media_pc = sum(peso * renda) / sum(peso),
      renda_mediana_pc = mediana_ponderada(renda, peso),
      prop_renda_zero = sum(peso[!pos]) / sum(peso),
      gini = gini_ponderado(renda, peso),
      n_obs_renda_pos = sum(pos),
      gini_sem_zero = if (any(pos)) gini_ponderado(renda[pos], peso[pos]) else NA_real_
    )
  }, by = by]

  # Sinalização e supressão (NA) de Gini instável/indefinido
  res[, motivo_na := fcase(
    renda_media_pc == 0, "renda_total_zero",
    n_obs < n_min, sprintf("amostra_pequena(<%d)", n_min),
    default = NA_character_
  )]
  res[, motivo_na_sem_zero := fcase(
    n_obs_renda_pos == 0L, "sem_renda_positiva",
    n_obs_renda_pos < n_min, sprintf("amostra_pequena(<%d)", n_min),
    default = NA_character_
  )]
  res[!is.na(motivo_na), gini := NA_real_]
  res[!is.na(motivo_na_sem_zero), gini_sem_zero := NA_real_]
  res[, amostra_pequena := n_obs < n_min]
  res[]
}
