#pragma once
// processamento.h — contagem de células em imagens de microscopia.
//
// processamento.cu : segmentação em CUDA (GPU) e a mesma segmentação em C++ (CPU)
// main.cpp         : leitura da imagem, contagem e áreas com OpenCV, resultados

#include <opencv2/core.hpp>
#include <string>

enum class Filtro {
    Mediana9x9,
    Mediana11x11,
};

struct Parametros {
    int janela = 41;     // janela do limiar adaptativo (ímpar)
    int C = 6;           // pixel é parede se valor < média da janela - C
    int fechamento = 1;  // iterações de fechamento (fecha falhas nas paredes)
    int abertura = 1;    // iterações de abertura (limpa o interior das células)
    int morfo = 3;       // tamanho da janela da morfologia: 3 (3x3) ou 5 (5x5)
    Filtro filtro = Filtro::Mediana9x9;
};

// Tempo de cada etapa, em milissegundos.
struct Tempos {
    double transferencia = 0;  // upload + download (só GPU)
    double cinza = 0, suavizacao = 0, limiar = 0, morfologia = 0;
    double processamento() const { return cinza + suavizacao + limiar + morfologia; }
    double total() const { return transferencia + processamento(); }
};

// Recebem a imagem colorida (BGR) e devolvem a máscara das células
// (255 = interior de célula, 0 = parede ou fundo).
cv::Mat segmentarGPU(const cv::Mat& bgr, const Parametros& p, Tempos& t);
cv::Mat segmentarCPU(const cv::Mat& bgr, const Parametros& p, Tempos& t);

bool gpuDisponivel(std::string& nome);
