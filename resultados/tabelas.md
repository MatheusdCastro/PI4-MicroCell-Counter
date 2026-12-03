# Resultados

## Imagens reais

| Imagem | Resolução | Inteiras | Cortadas pela borda | Área média (px) |
|---|---|---|---|---|
| cebola_azul_alongada.jpg | 960x640 | 6 | 18 | 22139 |
| cebola_azul_nucleos.jpg | 1280x851 | 4 | 14 | 75930 |
| cebola_bolhas_ar.jpg | 1250x798 | 13 | 13 | 17388 |
| cebola_campo_circular.jpg | 960x999 | 22 | 2 | 23814 |
| cebola_verde_grandes.jpg | 1280x960 | 1 | 12 | 7144 |
| cebola_violeta.jpg | 548x364 | 9 | 21 | 5744 |

## Validação com gabarito (imagens sintéticas)

| Densidade | Gabarito (média) | Contado (média) | Erro absoluto médio (%) |
|---|---|---|---|
| baixa | 6.7 | 1.3 | 81.0 |
| media | 34.0 | 23.0 | 35.4 |
| alta | 107.3 | 65.0 | 40.0 |
| muito_alta | 236.3 | 34.3 | 85.2 |

## Desempenho CPU x GPU (ms, média de 10 execuções)

| Resolução | CPU | GPU (só kernels) | GPU (com transferências) | Speedup | Speedup c/ transf. | Pixels diferentes |
|---|---|---|---|---|---|---|
| 512x384 | 238.6 | 1.47 | 1.73 | 162.0x | 138.2x | 0 |
| 1024x768 | 1055.6 | 5.37 | 5.92 | 196.7x | 178.2x | 0 |
| 2048x1536 | 3555.4 | 19.68 | 21.50 | 180.7x | 165.4x | 0 |
| 4096x3072 | 13103.5 | 75.32 | 81.62 | 174.0x | 160.5x | 0 |
