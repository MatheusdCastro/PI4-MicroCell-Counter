# Contagem de Células em Imagens Microscópicas com CUDA — Projeto 13 (PI IV)

Conta as células de imagens de epiderme de cebola. A segmentação (limiarização
e morfologia) roda em **CUDA**; a contagem e as áreas são feitas com **OpenCV**.
A mesma segmentação também roda na CPU, para comparar o tempo e conferir se as
duas máscaras saem iguais.

## Arquivos

| Arquivo | Conteúdo |
|---|---|
| `main.cpp` | lê a imagem, chama a segmentação, conta as células (OpenCV), salva os resultados |
| `processamento.cu` | kernels CUDA (cinza, mediana 9x9 e 11x11, limiar adaptativo, erosão/dilatação 3x3 e 5x5) e a versão CPU |
| `processamento.h` | parâmetros e declarações das funções |
| `Makefile` | compilação |
| `scripts/rodar_testes.sh` | roda todos os testes e gera `resultados/tabelas.md` |
| `dados/reais/` | 6 imagens de epiderme de cebola |
| `dados/sinteticas/` | 12 imagens sintéticas + `gabarito.csv` com a contagem correta |
| `scripts/gerar_sinteticas.py` | opcional: script em Python que gerou as imagens sintéticas (não é preciso rodar) |

## Compilar

Requisitos: CUDA Toolkit, OpenCV 4 (`libopencv-dev`) e g++ com C++17.

```bash
make
```

Se a pasta veio de uma máquina Windows, rode antes:

```bash
chmod +x scripts/*
sed -i 's/\r$//' Makefile scripts/* *.cpp *.cu *.h
```

## Executar

```bash
./contar_celulas dados/reais/cebola_violeta.jpg
./contar_celulas imagem.jpg pasta_saida --gt 109                 # compara com uma contagem conhecida
./contar_celulas imagem.jpg --filtro mediana11 --morfo 5         # usa mediana 11x11 e morfologia 5x5
./contar_celulas imagem.jpg --janela 61 --c 8                    # ajusta o limiar adaptativo
./contar_celulas imagem.jpg --escala 2048                        # redimensiona para 2048 px de largura antes
```

### Parâmetros de linha de comando

| Parâmetro | Valores | Padrão | Descrição |
|---|---|---|---|
| `--filtro` | `mediana9`, `mediana11` | `mediana9` | Tamanho do kernel do filtro da mediana (`9x9` ou `11x11`) |
| `--morfo` | `3`, `5` | `3` | Tamanho da janela das operações morfológicas (`3x3` ou `5x5`) |
| `--janela` | inteiro ímpar | `41` | Janela do limiar adaptativo |
| `--c` | inteiro | `6` | Constante subtraída da média no limiar adaptativo |
| `--gt` | inteiro | — | Gabarito esperado de células inteiras (para cálculo de erro) |
| `--escala` | inteiro (px) | — | Redimensiona a imagem para esta largura antes de processar |
| `--resumo` | caminho `.csv` | — | Acrescenta uma linha de resumo de métricas e tempos ao CSV |

Saída no terminal (exemplo):

```
Imagem: cebola_violeta.jpg (548x364)
Total de celulas (inclui cortadas): 29 | inteiras: 8 | cortadas pela borda: 21
Area media (inteiras): 6446.12 px
CPU: 34.1 ms (cinza ..., mediana ..., limiar ..., morfologia ...)
GPU (NVIDIA ...): ... ms + ... ms de transferencia (...)
Speedup: ...x so processamento, ...x com transferencias
Pixels diferentes entre CPU e GPU: 0 (mascaras identicas)
```

Arquivos gerados em `resultados/<nome_da_imagem>/`:

- `mascara.png`: células em branco
- `sobreposicao.png`: imagem original com as todas as células numeradas: inteiras em verde e cortadas pela borda em vermelho
- `celulas.csv`: área e centro de cada célula

## Testes

```bash
make testes        # ou ./scripts/rodar_testes.sh
```

Roda as 6 imagens reais, as 12 imagens sintéticas com gabarito (4 densidades:
20, 60, 150 e 300 células) e a mesma imagem em 4 tamanhos (512 a 4096 px de
largura) para medir o desempenho. Só usa o próprio programa e comandos do
shell (bash e awk), sem Python. As tabelas ficam em `resultados/tabelas.md`.

As imagens sintéticas já vêm prontas. Elas foram criadas por
`scripts/gerar_sinteticas.py` (Python com `opencv-python` e `numpy`), que só é
necessário para gerar imagens novas.

A contagem principal e a coluna `total` incluem células inteiras e cortadas. A numeração da sobreposição corresponde à coluna `celula` do CSV. O filtro de área mínima continua aplicado a ambas. A área média e `--gt` continuam considerando apenas as inteiras, conforme o gabarito sintético existente.
