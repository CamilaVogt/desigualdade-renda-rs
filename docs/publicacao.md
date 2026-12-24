# Publicação: comandos

**A opção B foi executada em 24/12/2026**, com a confirmação da autora. O site está em <https://camilavogt.github.io/desigualdade-renda-rs/>.
Cada novo envio também precisa de confirmação. Os comandos são para o PowerShell, a partir da raiz do projeto.

## 0. Antes de qualquer opção

1. Autoria e financiamento: já preenchidos (Camila de Moura Vogt; Edital FAPERGS 10/2024 – ARD/ARC).
2. Renderize o site de novo e rode a verificação, com o `quarto preview` fechado:

```powershell
$env:QUARTO_R = "C:/Program Files/R/R-4.4.3/bin/R.exe"
$quarto = "C:\Program Files\RStudio\resources\app\bin\quarto\bin\quarto.exe"
Set-Location site
Remove-Item -Recurse -Force _freeze, .quarto, _site -ErrorAction SilentlyContinue
& $quarto render
Set-Location ..
& "C:\Program Files\R\R-4.4.3\bin\Rscript.exe" -e "source('scripts/18_verificar_site.R', encoding = 'UTF-8')"
```

## Opção A: Quarto Pub (só o site)

O Quarto Pub publica o site **sem** o repositório. É a opção mais simples.

```powershell
Set-Location site
& $quarto publish quarto-pub --no-render
```

- Na primeira vez, o Quarto abre o navegador para você entrar na sua conta do Quarto Pub e autorizar.
- O `--no-render` publica o `_site/` já conferido pelo script 18.
- O Quarto cria `site/_publish.yml` com o endereço do site. Esse arquivo pode ser versionado.
- O Quarto Pub não tem página privada: o site fica **público**.

## Opção B: GitHub (repositório) + GitHub Pages (site) · **escolhida** (22/12/2026)

### B1. Criar o repositório local e conferir o que entra

```powershell
git init -b main
git add .
git status
```

Antes de qualquer commit, a busca abaixo deve sair **vazia**. Se aparecer algum arquivo, ele não pode entrar.

```powershell
git ls-files | Select-String -Pattern '\.parquet$|\.zip$|NAO_PUBLICAR|^data/|^outputs/tabelas/|^Documentacao/|\.Renviron$'
```

```powershell
git commit -m "Desigualdade de renda no RS (Censo 2022): análise e site"
```

### B2. Enviar ao GitHub

Troque `USUARIO` pelo seu usuário. O repositório pode ser criado como `--private` e aberto depois.

```powershell
gh repo create USUARIO/desigualdade-renda-rs --private --source . --remote origin --push
```

Sem o `gh`: crie o repositório vazio em github.com e rode:

```powershell
git remote add origin https://github.com/USUARIO/desigualdade-renda-rs.git
git push -u origin main
```

### B3. Publicar o site no GitHub Pages

```powershell
Set-Location site
& $quarto publish gh-pages --no-render
```

- O Quarto cria o ramo `gh-pages` só com o conteúdo de `_site/` e o envia ao GitHub.
- Depois, em *Settings → Pages* do repositório, confira se a fonte é o ramo `gh-pages`, na pasta `/ (root)`.
- No plano gratuito do GitHub, o Pages exige **repositório público**.
- O site fica em `https://USUARIO.github.io/desigualdade-renda-rs/`.
- O projeto Quarto fica na subpasta `site/` do repositório. Se o `quarto publish gh-pages` não aceitar isso
  nesta versão (1.9.38), dá para publicar a pasta `_site/` por uma GitHub Action. O site não pode ser
  renderizado no GitHub, porque os scripts dependem dos microdados. Mas as páginas leem só `site/dados/`, e o
  `_freeze/` está versionado.

## O que vai a público em cada opção

| | Quarto Pub | GitHub + Pages |
|---|---|---|
| Site (8 páginas, `site/dados/` com supressão) | sim | sim |
| Código, pacote, testes, documentação (`docs/`) | não | sim |
| Microdados, Parquet, `outputs/tabelas/` | não | não (`.gitignore`) |

## Como foi feito e como atualizar

- O repositório foi criado pelo site do GitHub (público, vazio), porque o `gh` não está instalado.
- O `quarto publish gh-pages` funcionou com o projeto na subpasta `site/`. Antes foi preciso criar o ramo `gh-pages` vazio.
- Para atualizar: renderize e rode o script 18 (seção 0), faça commit e `git push`, e rode, em `site/`:

```powershell
& $quarto publish gh-pages --no-render --no-prompt --no-browser
```
