#!/usr/bin/env bash
# Roda todos os testes combinando morfologia (3x3 e 5x5) com mediana (9x9 e 11x11),
# separando imagens e tabelas por diretório.
set -e
cd "$(dirname "$0")/.."
[ -x contar_celulas ] || make

COMBINACOES=(
    "3:mediana9:morfo3_mediana9"
    "3:mediana11:morfo3_mediana11"
    "5:mediana9:morfo5_mediana9"
    "5:mediana11:morfo5_mediana11"
)

> resultados/tabelas.md

for entrada in "${COMBINACOES[@]}"; do
    IFS=: read -r morfo filtro dir <<< "$entrada"
    base="resultados/$dir"
    mkdir -p "$base"
    rm -f "$base"/*.csv

    echo "========================================"
    echo "Executando: morfo ${morfo}x${morfo} + $filtro -> $base"
    echo "========================================"

    # 1. Imagens reais
    for img in dados/reais/*.jpg; do
        ./contar_celulas "$img" "$base/reais/$(basename "$img" .jpg)" \
            --morfo "$morfo" --filtro "$filtro" --resumo "$base/reais.csv"
    done

    # 2. Imagens sintéticas com gabarito, em 4 densidades
    tail -n +2 dados/sinteticas/gabarito.csv | while IFS=, read -r nome densidade celulas gabarito; do
        ./contar_celulas "dados/sinteticas/$nome" "$base/sinteticas/${nome%.png}" \
            --morfo "$morfo" --filtro "$filtro" --gt "$gabarito" --resumo "$base/sinteticas.csv"
    done

    # 3. Desempenho: a mesma imagem redimensionada para 4 larguras
    for w in 512 1024 2048 4096; do
        ./contar_celulas dados/sinteticas/alta_1.png "$base/escala/largura_$w" \
            --morfo "$morfo" --filtro "$filtro" --escala "$w" --resumo "$base/escala.csv"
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
