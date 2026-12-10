// main.cpp — contar_celulas
//
// Uso: contar_celulas <imagem> [pasta_saida] [--gt N] [--resumo arquivo.csv]
//                     [--janela N] [--c N] [--escala LARGURA]
//
// 1. Segmenta a imagem na GPU e na CPU (processamento.cu) e compara as máscaras.
// 2. Conta as células e mede as áreas com OpenCV (componentes conectados).
// 3. Salva a máscara, a imagem com as células marcadas e um CSV com as áreas.

#include "processamento.h"

#include <opencv2/imgcodecs.hpp>
#include <opencv2/imgproc.hpp>

#include <filesystem>
#include <fstream>
#include <iostream>
#include <string>
#include <vector>

namespace fs = std::filesystem;

const int REPETICOES = 10;           // execuções para tirar a média de tempo
const double AREA_MINIMA = 0.001;    // componentes menores que 0,1% da imagem são ruído

struct Celula {
    int rotulo, area;
    cv::Point2d centro;
    bool tocaBorda;  // célula cortada pela borda da imagem
};

static std::string nomeFiltro(Filtro f) {
    switch (f) {
        case Filtro::Mediana9x9:   return "mediana9";
        case Filtro::Mediana11x11: return "mediana11";
    }
    return "desconhecido";
}

int main(int argc, char** argv) try {
    if (argc < 2) {
        std::cerr << "Uso: contar_celulas <imagem> [pasta_saida] [--gt N] [--resumo arquivo.csv]"
                     " [--janela N] [--c N] [--escala LARGURA] [--filtro mediana9|mediana11] [--morfo 3|5]\n";
        return 1;
    }

    // ---------------------------------------------------------------- argumentos
    fs::path arquivoImagem = argv[1];
    fs::path pasta = fs::path("resultados") / arquivoImagem.stem();
    std::string arquivoResumo;
    int gabarito = -1;
    int escala = 0;  // > 0: redimensiona a imagem para essa largura (teste de desempenho)
    Parametros p;
    for (int i = 2; i < argc; i++) {
        std::string a = argv[i];
        if (a == "--gt" && i + 1 < argc) gabarito = std::stoi(argv[++i]);
        else if (a == "--resumo" && i + 1 < argc) arquivoResumo = argv[++i];
        else if (a == "--janela" && i + 1 < argc) p.janela = std::stoi(argv[++i]) | 1;  // força ímpar
        else if (a == "--c" && i + 1 < argc) p.C = std::stoi(argv[++i]);
        else if (a == "--escala" && i + 1 < argc) escala = std::stoi(argv[++i]);
        else if (a == "--filtro" && i + 1 < argc) {
            std::string f = argv[++i];
            if (f == "mediana9") p.filtro = Filtro::Mediana9x9;
            else if (f == "mediana11") p.filtro = Filtro::Mediana11x11;
            else throw std::runtime_error("Filtro invalido: " + f);
        }
        else if (a == "--morfo" && i + 1 < argc) {
            p.morfo = std::stoi(argv[++i]);
            if (p.morfo != 3 && p.morfo != 5)
                throw std::runtime_error("Morfologia invalida (use 3 ou 5): " + std::to_string(p.morfo));
        }
        else pasta = a;
    }

    cv::Mat imagem = cv::imread(arquivoImagem.string(), cv::IMREAD_COLOR);
    if (imagem.empty()) throw std::runtime_error("Erro ao abrir a imagem " + arquivoImagem.string());
    if (escala > 0)
        cv::resize(imagem, imagem, cv::Size(escala, escala * imagem.rows / imagem.cols));
    fs::create_directories(pasta);
    std::cout << "Imagem: " << arquivoImagem.filename().string() << " (" << imagem.cols << "x"
              << imagem.rows << ")\n";

    // ---------------------------------------------------------------- segmentação
    Tempos tCPU, tGPU, t;
    cv::Mat mascaraCPU, mascaraGPU;

    for (int k = 0; k < REPETICOES; k++) {
        mascaraCPU = segmentarCPU(imagem, p, t);
        tCPU.cinza += t.cinza / REPETICOES;
        tCPU.suavizacao += t.suavizacao / REPETICOES;
        tCPU.limiar += t.limiar / REPETICOES;
        tCPU.morfologia += t.morfologia / REPETICOES;
    }

    std::string nomeGPU;
    bool temGPU = gpuDisponivel(nomeGPU);
    long long pixelsDiferentes = -1;
    if (temGPU) {
        segmentarGPU(imagem, p, t);  // aquecimento: a 1ª chamada inicializa a GPU
        for (int k = 0; k < REPETICOES; k++) {
            mascaraGPU = segmentarGPU(imagem, p, t);
            tGPU.transferencia += t.transferencia / REPETICOES;
            tGPU.cinza += t.cinza / REPETICOES;
            tGPU.suavizacao += t.suavizacao / REPETICOES;
            tGPU.limiar += t.limiar / REPETICOES;
            tGPU.morfologia += t.morfologia / REPETICOES;
        }
        pixelsDiferentes = cv::countNonZero(mascaraCPU != mascaraGPU);
    } else {
        std::cout << "Aviso: nenhuma GPU CUDA encontrada; usando so a versao CPU.\n";
    }
    cv::Mat mascara = temGPU ? mascaraGPU : mascaraCPU;

    // ---------------------------------------------------------------- contagem (OpenCV)
    cv::Mat rotulos, stats, centros;
    int n = cv::connectedComponentsWithStats(mascara, rotulos, stats, centros, 4);
    int areaMinima = (int)(AREA_MINIMA * imagem.total());

    std::vector<Celula> celulas;
    for (int i = 1; i < n; i++) {  // rótulo 0 = fundo
        int x = stats.at<int>(i, cv::CC_STAT_LEFT), y = stats.at<int>(i, cv::CC_STAT_TOP);
        int w = stats.at<int>(i, cv::CC_STAT_WIDTH), h = stats.at<int>(i, cv::CC_STAT_HEIGHT);
        int area = stats.at<int>(i, cv::CC_STAT_AREA);
        if (area < areaMinima) continue;
        bool borda = x == 0 || y == 0 || x + w == imagem.cols || y + h == imagem.rows;
        celulas.push_back({i, area, {centros.at<double>(i, 0), centros.at<double>(i, 1)}, borda});
    }
    int internas = 0;
    double somaAreas = 0;
    for (const Celula& c : celulas)
        if (!c.tocaBorda) { internas++; somaAreas += c.area; }
    double areaMedia = internas ? somaAreas / internas : 0;

    // ---------------------------------------------------------------- imagens e CSV
    // Sobreposição: todas numeradas; inteiras em verde, cortadas em vermelho.
    cv::Mat cores = imagem.clone();
    for (const Celula& c : celulas)
        cores.setTo(c.tocaBorda ? cv::Scalar(60, 60, 230) : cv::Scalar(80, 200, 80), rotulos == c.rotulo);
    cv::Mat sobreposicao;
    cv::addWeighted(imagem, 0.6, cores, 0.4, 0, sobreposicao);
    int numero = 0;
    for (const Celula& c : celulas) {
        std::vector<std::vector<cv::Point>> contornos;
        cv::findContours(rotulos == c.rotulo, contornos, cv::RETR_EXTERNAL, cv::CHAIN_APPROX_SIMPLE);
        cv::drawContours(sobreposicao, contornos, -1,
                         c.tocaBorda ? cv::Scalar(0, 0, 200) : cv::Scalar(0, 130, 0), 2);
        cv::putText(sobreposicao, std::to_string(++numero), c.centro - cv::Point2d(8, -6),
                        cv::FONT_HERSHEY_SIMPLEX, 0.6, cv::Scalar(0, 0, 0), 2);
    }
    cv::imwrite((pasta / "mascara.png").string(), mascara);
    cv::imwrite((pasta / "sobreposicao.png").string(), sobreposicao);

    std::ofstream csv(pasta / "celulas.csv");
    csv << "celula,area_px,centro_x,centro_y,toca_borda\n";
    for (size_t k = 0; k < celulas.size(); k++)
        csv << k + 1 << ',' << celulas[k].area << ',' << celulas[k].centro.x << ','
            << celulas[k].centro.y << ',' << celulas[k].tocaBorda << '\n';

    // ---------------------------------------------------------------- relatório
    std::cout << "Total de celulas (inclui cortadas): " << celulas.size()
              << " | inteiras: " << internas << " | cortadas pela borda: "
              << celulas.size() - internas << "\n";
    std::cout << "Area media (inteiras): " << areaMedia << " px\n";
    if (gabarito >= 0)
        std::cout << "Gabarito (inteiras): " << gabarito << " | erro: " << internas - gabarito << "\n";
    std::string cfgStr = "morfo" + std::to_string(p.morfo) + "_" + nomeFiltro(p.filtro);
    std::cout << "CPU (" << cfgStr << "): " << tCPU.processamento() << " ms (cinza " << tCPU.cinza
              << ", suavizacao " << tCPU.suavizacao << ", limiar " << tCPU.limiar << ", morfologia "
              << tCPU.morfologia << ")\n";
    if (temGPU) {
        std::cout << "GPU (" << nomeGPU << ", " << cfgStr << "): " << tGPU.processamento() << " ms + "
                  << tGPU.transferencia << " ms de transferencia (cinza " << tGPU.cinza << ", suavizacao "
                  << tGPU.suavizacao << ", limiar " << tGPU.limiar << ", morfologia " << tGPU.morfologia << ")\n";
        std::cout << "Speedup: " << tCPU.processamento() / tGPU.processamento() << "x so processamento, "
                  << tCPU.processamento() / tGPU.total() << "x com transferencias\n";
        std::cout << "Pixels diferentes entre CPU e GPU: " << pixelsDiferentes
                  << (pixelsDiferentes == 0 ? " (mascaras identicas)" : " (ATENCAO)") << "\n";
    }
    std::cout << "Resultados em " << pasta.string() << "\n";

    // Uma linha por execução num CSV de resumo (usado pelos scripts de teste).
    if (!arquivoResumo.empty()) {
        bool novo = !fs::exists(arquivoResumo);
        std::ofstream r(arquivoResumo, std::ios::app);
        if (novo)
            r << "imagem,largura,altura,total,inteiras,gabarito,area_media,"
                 "cpu_cinza,cpu_mediana,cpu_limiar,cpu_morfo,cpu_total,"
                 "gpu_cinza,gpu_mediana,gpu_limiar,gpu_morfo,gpu_proc,gpu_transf,gpu_total,pixels_diferentes\n";
        r << arquivoImagem.filename().string() << ',' << imagem.cols << ',' << imagem.rows << ','
          << celulas.size() << ',' << internas << ',' << (gabarito >= 0 ? std::to_string(gabarito) : "")
          << ',' << areaMedia << ',' << tCPU.cinza << ',' << tCPU.suavizacao << ',' << tCPU.limiar << ','
          << tCPU.morfologia << ',' << tCPU.processamento();
        if (temGPU)
            r << ',' << tGPU.cinza << ',' << tGPU.suavizacao << ',' << tGPU.limiar << ',' << tGPU.morfologia
              << ',' << tGPU.processamento() << ',' << tGPU.transferencia << ',' << tGPU.total() << ','
              << pixelsDiferentes;
        else
            r << ",,,,,,,,";
        r << '\n';
    }
    return 0;
} catch (const std::exception& e) {
    std::cerr << "Erro: " << e.what() << '\n';
    return 1;
}
