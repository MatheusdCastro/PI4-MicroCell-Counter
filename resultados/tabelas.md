# Resultados

## Imagens reais

| Imagem | Resolução | Total | Inteiras | Cortadas pela borda | Área média (px) |
|---|---|---|---|---|---|
| cebola_azul_alongada.jpg | 960x640 | 26 | 6 | 20 | 11550 |
| cebola_azul_nucleos.jpg | 1280x851 | 22 | 7 | 15 | 43601 |
| cebola_bolhas_ar.jpg | 1250x798 | 32 | 15 | 17 | 22530 |
| cebola_campo_circular.jpg | 960x999 | 9 | 7 | 2 | 75874 |
| cebola_verde_grandes.jpg | 1280x960 | 12 | 1 | 11 | 9648 |
| cebola_violeta.jpg | 548x364 | 29 | 8 | 21 | 6638 |

## Validação com gabarito de células inteiras (imagens sintéticas)

| Densidade | Gabarito (média) | Contado (média) | Erro absoluto médio (%) |
|---|---|---|---|
| baixa | 6.7 | 6.7 | 0.0 |
| media | 34.0 | 34.3 | 0.9 |
| alta | 107.3 | 108.3 | 1.0 |
| muito_alta | 236.3 | 238.3 | 0.9 |

## Desempenho CPU x GPU (ms, média de 10 execuções)

| Resolução | CPU | GPU (só kernels) | GPU (com transferências) | Speedup | Speedup c/ transf. | Pixels diferentes |
|---|---|---|---|---|---|---|
| 512x384 | 128.1 | 0.40 | 0.48 | 322.1x | 266.6x | 0 |
| 1024x768 | 532.6 | 1.54 | 1.84 | 345.0x | 290.1x | 0 |
| 2048x1536 | 1836.2 | 5.73 | 6.77 | 320.3x | 271.1x | 0 |
| 4096x3072 | 6768.7 | 21.69 | 26.09 | 312.1x | 259.4x | 0 |
