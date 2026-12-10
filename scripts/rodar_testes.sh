#!/usr/bin/env bash
# Roda todos os testes para cada filtro (mediana 9x9, mediana 11x11,
# bilateral 7x7 e bilateral 9x9), separando imagens e tabelas por diretório.
set -e
cd "$(dirname "$0")/.."
[ -x contar_celulas ] || make

FILTROS=("mediana9:mediana_9x9" "mediana11:mediana_11x11" "bilateral7:bilateral_7x7" "bilateral9:bilateral_9x9")

> resultados/tabelas.md

for entrada in "${FILTROS[@]}"; do
    IFS=: read -r filtro dir <<< "$entrada"
    base="resultados/$dir"
    mkdir -p "$base"
    rm -f "$base"/*.csv

    echo "========================================"
    echo "Executando filtro: $filtro -> $base"
    echo "========================================"

    # 1. Imagens reais
    for img in dados/reais/*.jpg; do
        ./contar_celulas "$img" "$base/reais/$(basename "$img" .jpg)" \
            --filtro "$filtro" --resumo "$base/reais.csv"
    done

    # 2. Imagens sintéticas com gabarito, em 4 densidades
    tail -n +2 dados/sinteticas/gabarito.csv | while IFS=, read -r nome densidade celulas gabarito; do
        ./contar_celulas "dados/sinteticas/$nome" "$base/sinteticas/${nome%.png}" \
            --filtro "$filtro" --gt "$gabarito" --resumo "$base/sinteticas.csv"
    done

    # 3. Desempenho: a mesma imagem redimensionada para 4 larguras
    for w in 512 1024 2048 4096; do
        ./contar_celulas dados/sinteticas/alta_1.png "$base/escala/largura_$w" \
            --filtro "$filtro" --escala "$w" --resumo "$base/escala.csv"
    done

    # 4. Tabelas do filtro
    {
    echo "# Resultados — $dir"
    echo
    echo "## Imagens reais"
    echo
    echo "| Imagem | Resolução | Total | Inteiras | Cortadas pela borda | Área média (px) |"
    echo "|---|---|---|---|---|---|"
    awk -F, 'NR>1 {printf "| %s | %sx%s | %s | %s | %d | %.0f |\n", $1, $2, $3, $4, $5, $4-$5, $7}' "$base/reais.csv"
    echo
    echo "## Validação com gabarito de células inteiras (imagens sintéticas)"
    echo
    echo "| Densidade | Gabarito (média) | Contado (média) | Erro absoluto médio (%) |"
    echo "|---|---|---|---|"
    awk -F, 'NR>1 {d=$1; sub(/_[0-9]+\.png$/, "", d); n[d]++; g[d]+=$6; c[d]+=$5; e=($5-$6)/$6*100; if (e<0) e=-e; err[d]+=e}
             END {split("baixa media alta muito_alta", ordem, " ");
                  for (i=1; i<=4; i++) { d=ordem[i]; if (n[d]) printf "| %s | %.1f | %.1f | %.1f |\n", d, g[d]/n[d], c[d]/n[d], err[d]/n[d] } }' \
        "$base/sinteticas.csv"
    echo
    echo "## Desempenho CPU x GPU (ms, média de 10 execuções)"
    echo
    echo "| Resolução | CPU | GPU (só kernels) | GPU (com transferências) | Speedup | Speedup c/ transf. | Pixels diferentes |"
    echo "|---|---|---|---|---|---|---|"
    awk -F, 'NR>1 { if ($19 == "") printf "| %sx%s | %.1f | sem GPU | | | | |\n", $2, $3, $12;
                   else printf "| %sx%s | %.1f | %.2f | %.2f | %.1fx | %.1fx | %s |\n", $2, $3, $12, $17, $19, $12/$17, $12/$19, $20 }' \
        "$base/escala.csv"
    } > "$base/tabelas.md"

    {
        cat "$base/tabelas.md"
        echo
        echo "---"
        echo
    } >> resultados/tabelas.md
done

cat resultados/tabelas.md
