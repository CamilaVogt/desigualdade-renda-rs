# Utilidades do site: leitura das tabelas agregadas (site/dados/) e formatação pt-BR.
# Nenhum processamento pesado aqui: só leitura e formatação (as tabelas vêm de scripts/17).
suppressPackageStartupMessages({ library(data.table); library(reactable); library(htmltools) })

DADOS <- "dados"
ler <- function(x) fread(file.path(DADOS, paste0(x, ".csv")), encoding = "UTF-8")
FONTE <- "Fonte: IBGE, Censo Demográfico 2022, amostra (microdados de acesso controlado). Elaboração própria."
OKABE <- c(laranja = "#E69F00", azul_claro = "#56B4E9", verde = "#009E73", amarelo = "#F0E442",
           azul = "#0072B2", vermelho = "#D55E00", rosa = "#CC79A7", preto = "#000000")

# ---- formatação
num <- function(x, d = 3) formatC(x, format = "f", digits = d, big.mark = ".", decimal.mark = ",")
pct <- function(x, d = 1) paste0(num(100 * x, d), "%")
reais <- function(x, d = 0) paste0("R$ ", num(x, d))
inteiro <- function(x) formatC(round(x), format = "d", big.mark = ".")
ic <- function(a, b, d = 3, f = num) paste0("[", f(a, d), "; ", f(b, d), "]")
vezes <- function(x, d = 1) paste0(num(x, d), " vez", ifelse(round(x, d) >= 2, "es", ""))
# número por extenso para inícios de frase curtos (até 10)
extenso <- function(n) c("zero", "um", "dois", "três", "quatro", "cinco", "seis", "sete", "oito", "nove", "dez")[n + 1]

# ---- acesso às estimativas do RS (formato longo)
EST <- ler("estimativas_rs")
est <- function(ind, part = "estado", cat = NULL) {
  x <- EST[EST$indicador == ind & EST$particao == part]
  if (!is.null(cat)) x <- x[x$categoria == cat]
  stopifnot(nrow(x) == 1L)
  x
}
val <- function(...) est(...)$estimativa

# texto alternativo das figuras (gerado por scripts/13_figuras.R)
ALT <- fread(file.path("figuras", "texto_alternativo.csv"), encoding = "UTF-8")
alt <- function(arq) { a <- ALT[ALT$arquivo == arq, texto_alternativo]; stopifnot(length(a) == 1L); a }

# ---- reactable em português
options(reactable.language = reactableLang(
  searchPlaceholder = "Buscar", noData = "Nenhum registro", pageInfo = "{rowStart} a {rowEnd} de {rows} linhas",
  pagePrevious = "Anterior", pageNext = "Próxima", pagePreviousLabel = "Página anterior",
  pageNextLabel = "Próxima página", pageSizeOptions = "Mostrar {rows}"))
col_num <- function(nome, d = 3, ...) colDef(name = nome, align = "right", na = "—",
  format = colFormat(digits = d, separators = TRUE, locales = "pt-BR"), ...)
col_pct <- function(nome, d = 1, ...) colDef(name = nome, align = "right", na = "—",
  format = colFormat(percent = TRUE, digits = d, locales = "pt-BR"), ...)
col_reais <- function(nome, ...) colDef(name = nome, align = "right", na = "—",
  format = colFormat(prefix = "R$ ", digits = 0, separators = TRUE, locales = "pt-BR"), ...)
col_int <- function(nome, ...) colDef(name = nome, align = "right", na = "—",
  format = colFormat(digits = 0, separators = TRUE, locales = "pt-BR"), ...)
CLASSE <- c(normal = "", cautela = "use com cautela", suprimir = "suprimido (amostra pequena)")
rotulo_classe <- function(v) unname(CLASSE[v])
col_classe <- function(nome = "Qualidade") colDef(name = nome, na = "")

# parâmetros de método (semente, R do bootstrap, limites D16), gerados por scripts/17
PAR <- ler("parametros")
par <- function(p) PAR[PAR$parametro == p, valor]
