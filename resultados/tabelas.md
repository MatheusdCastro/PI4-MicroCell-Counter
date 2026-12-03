# Resultados

## Imagens reais

| Imagem | Resolução | Total | Inteiras | Cortadas pela borda | Área média (px) |
|---|---|---|---|---|---|
| cebola_azul_alongada.jpg | 960x640 | 24 | 6 | 18 | 22139 |
| cebola_azul_nucleos.jpg | 1280x851 | 18 | 4 | 14 | 75930 |
| cebola_bolhas_ar.jpg | 1250x798 | 26 | 13 | 13 | 17388 |
| cebola_campo_circular.jpg | 960x999 | 24 | 22 | 2 | 23814 |
| cebola_verde_grandes.jpg | 1280x960 | 13 | 1 | 12 | 7144 |
| cebola_violeta.jpg | 548x364 | 30 | 9 | 21 | 5744 |

## Validação com gabarito de células inteiras (imagens sintéticas)

| Densidade | Gabarito (média) | Contado (média) | Erro absoluto médio (%) |
|---|---|---|---|
| baixa | 6.7 | 1.3 | 81.0 |
| media | 34.0 | 23.0 | 35.4 |
| alta | 107.3 | 65.0 | 40.0 |
| muito_alta | 236.3 | 34.3 | 85.2 |

## Desempenho CPU x GPU (ms, média de 10 execuções)

| Resolução | CPU | GPU (só kernels) | GPU (com transferências) | Speedup | Speedup c/ transf. | Pixels diferentes |
|---|---|---|---|---|---|---|
| 512x384 | 241.6 | 1.47 | 1.71 | 164.8x | 141.5x | 0 |
| 1024x768 | 1050.9 | 5.29 | 5.82 | 198.6x | 180.5x | 0 |
| 2048x1536 | 3549.9 | 19.09 | 20.85 | 186.0x | 170.3x | 0 |
| 4096x3072 | 13069.0 | 68.44 | 75.94 | 191.0x | 172.1x | 0 |
