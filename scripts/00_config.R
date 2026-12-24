# Configuração comum a todos os scripts. Rodar sempre a partir da raiz do projeto
# ("Censo 2022"), por exemplo:
#   Rscript -e "source('scripts/01_converter_rs_parquet.R', encoding = 'UTF-8')"
#
# Os microdados originais ficam onde o usuário os salvou (raiz do projeto) e são
# tratados como SOMENTE LEITURA ("data/raw" lógico). Nenhum script grava neles.

CFG <- list(
  uf = "43",
  zip_controlado = "microdados_censo_amostra_2022_posicional_20260922_152534.zip",
  zip_publico = "Todas_as_UFs.zip",
  layout_controlado = file.path("Documentacao", "Layout Microdados CD2022 - acesso Controlado.xlsx"),
  layout_publico = file.path("Documentacao", "Layout Microdados CD2022 - acesso Publico.xlsx"),
  dicionario = file.path("Documentacao", "Dicionario de Variaveis - Microdados CD2022.pdf"),
  dir_processed = file.path("data", "processed"),   # dados em nível de pessoa: NUNCA publicar
  dir_docs = "docs",
  dir_tabelas = file.path("outputs", "tabelas"),
  dir_figuras = file.path("outputs", "figuras"),
  linhas_por_bloco = 200000L
)

for (d in c(CFG$dir_processed, CFG$dir_docs, CFG$dir_tabelas, CFG$dir_figuras)) {
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
}
