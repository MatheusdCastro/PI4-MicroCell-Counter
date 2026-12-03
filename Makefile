# Compilação: make            (gera ./contar_celulas)
# Opcional:   make ARCH=-arch=sm_86   (ex.: RTX 30xx; sm_89 para RTX 40xx)
CXX := g++
NVCC := nvcc
ARCH ?= -arch=native
CFLAGS := $(shell pkg-config --cflags opencv4)
LIBS := $(shell pkg-config --libs opencv4)

all: contar_celulas

main.o: main.cpp processamento.h
	$(CXX) -O2 -std=c++17 -Wall $(CFLAGS) -c main.cpp -o main.o

processamento.o: processamento.cu processamento.h
	$(NVCC) -O2 -std=c++17 $(ARCH) $(CFLAGS) -c processamento.cu -o processamento.o

contar_celulas: main.o processamento.o
	$(NVCC) $(ARCH) main.o processamento.o -o contar_celulas $(LIBS)

# Roda todos os testes (imagens reais + sintéticas) e gera as tabelas/gráficos.
testes: contar_celulas
	./scripts/rodar_testes.sh

clean:
	rm -f main.o processamento.o contar_celulas

.PHONY: all clean testes
