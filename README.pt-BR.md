# Depth Pro 2 Docker (Windows + Docker Desktop + NVIDIA)

[English](README.md) | **Português (Brasil)**

Roda o [Depth Pro 2](https://github.com/apple-aiml-research/ml-depth-pro-2) da Apple localmente num
container Docker, usando a sua GPU NVIDIA. Funciona com imagens e vídeos, pela CLI oficial `depth-pro-2`.

## Exemplo

https://github.com/user-attachments/assets/c105650c-7ffe-490d-bdf9-1d03d0f11a7e

## Pré-requisitos
- Windows 10/11 com driver NVIDIA atualizado.
- Docker Desktop usando o backend WSL2.

## Passo a passo (com o Docker já instalado)
O Docker monta uma **imagem** uma vez só: Python, PyTorch e o código do Depth Pro 2 (vários GB).
Cada execução cria um **container** temporário a partir dessa imagem, processa o arquivo e é
apagado (`--rm`). Os seus arquivos, os resultados e os pesos dos modelos ficam nas pastas
`input`, `output` e `models`.

1. **Baixe o projeto.** Clone com `git clone https://github.com/gabrielaleluia/Docker-Depth-Pro2.git`, ou baixe o ZIP e extraia numa
   pasta sem caracteres especiais, por exemplo `C:\AI\depthpro2-docker`.
2. **Abra o Docker Desktop** e espere aparecer "Engine running". Em
   *Settings → General*, a opção "Use the WSL 2 based engine" precisa estar ligada.
3. **Confira a GPU.** Abra um terminal (cmd ou PowerShell) na pasta do projeto e rode
   `docker run --rm --gpus=all nvcr.io/nvidia/k8s/cuda-sample:nbody nbody -gpu -benchmark`
   (ou `.\test-gpu.ps1`). Devem aparecer o nome da sua GPU e um resultado de benchmark.
   Se der erro, atualize o driver NVIDIA e o Docker Desktop antes de continuar.
4. **Faça o build da imagem** (só na primeira vez, leva alguns minutos):
   `docker compose build` (ou `.\build.ps1`). Dá para pular este passo: o `DepthPro2.bat` faz o
   build sozinho quando a imagem não existe.
5. **Processe um arquivo.** Dê dois cliques no `DepthPro2.bat` ou arraste uma imagem/vídeo em cima
   dele (veja a próxima seção). Na primeira vez que cada modelo é usado, os pesos são baixados para
   a pasta `models`. Nas próximas vezes, ele carrega de lá.
6. **Pegue os resultados** na pasta `output`.

Ao baixar uma versão nova deste projeto, rode `docker compose build` de novo.

## Início rápido: DepthPro2.bat
O jeito mais fácil de rodar é o `DepthPro2.bat`. Não precisa abrir terminal.

- **Arrastando:** solte uma ou mais imagens/vídeos em cima do `DepthPro2.bat`. Arquivos de fora da pasta `input` são copiados para lá.
- **Com dois cliques:** os arquivos da pasta `input` aparecem numerados. Digite o número ou arraste
  qualquer arquivo para a janela. `0` sai.

O que ele faz:
1. Abre o Docker Desktop se estiver fechado e faz o build da imagem na primeira vez.
2. Confere o(s) arquivo(s) e depois pergunta o modelo (1 = S, 2 = B, 3 = L, 4 = H+).
3. Para vídeos, pergunta se também deve salvar PNG 16 bits e NPZ de cada frame. Esses arquivos ocupam muito espaço em disco.
4. Processa e mostra um resumo de VRAM: pico de VRAM da tarefa, pico total da GPU e tempo.
5. Oferece **[C] Continuar** (limpa a tela e volta para a lista), **[A] Abrir pasta output** ou **[S] Sair**.

O resumo de VRAM vem do `vram-monitor.ps1`, que precisa ficar na mesma pasta do .bat e não afeta o
desempenho. A "VRAM da tarefa" é uma estimativa: se outros programas usarem a GPU ao mesmo tempo,
eles entram na conta.

**Idioma:** as mensagens saem em português ou inglês, conforme o idioma de exibição do Windows.
Para forçar um idioma, edite `set "LANG_FORCE="` no começo do .bat (`pt` ou `en`).

## Uso manual
Build da imagem:
`docker compose build`

Imagem (coloque antes na pasta `input`):
`docker compose run --rm depthpro2 predict -i /input/image.jpg -o /output -m depthpro2-s --save-png16 --save-npz`

Vídeo:
`docker compose run --rm depthpro2 predict -i /input/video.mp4 -o /output -m depthpro2-s`

Em vídeo, acrescente `--save-png16 --save-npz` só se precisar dos arquivos de cada frame.

### Scripts PowerShell
- `test-gpu.ps1`: confere se a GPU chega ao Docker (o .bat não confere isso; rode se a GPU não for encontrada)
- `build.ps1`: refaz o build da imagem (o .bat só faz o build quando a imagem ainda não existe)

## Modelos
| Modelo | Observações |
|---|---|
| `depthpro2-s` | menor e mais rápido, 97 MB de pesos |
| `depthpro2-b` | |
| `depthpro2-l` | |
| `depthpro2-h` | H+, o maior (cerca de 3,5 GB). Pode precisar de mais VRAM do que uma GPU doméstica tem |

## Saídas (na pasta `output`)
| Entrada | Arquivo | Conteúdo |
|---|---|---|
| Imagem | `<nome>-depth.png` | inverso da profundidade em cores |
| Imagem | `<nome>-depth16.png` | inverso da profundidade em 16 bits |
| Imagem | `<nome>-depth.npz` | `depth` em metros (float32) e `focallength_px` |
| Vídeo | `<nome>-depth.mp4` | vídeo de profundidade em cores (mais PNG16/NPZ por frame, se pedido) |

## Onde os modelos ficam salvos
Os pesos são baixados na primeira vez que cada modelo é usado e ficam no seu disco:
`models\torch\hub\checkpoints`

Para liberar espaço, apague esses arquivos. Eles são baixados de novo quando forem necessários.

**Não quer guardar os modelos no PC?** Apague as linhas 6 a 8 do `docker-compose.yml`, o bloco
`environment:` com o `TORCH_HOME`:

```yaml
    environment:
      # Pesos baixados da CDN da Apple ficam em models/torch/hub/checkpoints (persistem entre execucoes)
      - TORCH_HOME=/models/torch
```

Assim os pesos ficam dentro do container temporário e são apagados junto com ele no fim da execução.
**Atenção:** a cada novo processamento o modelo é baixado de novo. Isso pode demorar e gasta muita
internet, principalmente com o H+ (cerca de 3,5 GB). Para voltar, recoloque as três linhas logo abaixo de `working_dir: /app`.

## Como atualizar o Depth Pro 2 e os modelos
A versão do Depth Pro 2 fica fixada na linha `ARG DEPTHPRO_COMMIT=...` do `Dockerfile`.

Para ver qual versão está instalada:
`docker image inspect depthpro2:local --format "{{ index .Config.Labels \"depthpro2.commit\" }}"`

**Para atualizar:**
1. Pegue o hash do commit novo na
   [lista de commits do repositório oficial](https://github.com/apple-aiml-research/ml-depth-pro-2/commits/main).
2. Troque o hash da linha `ARG DEPTHPRO_COMMIT=...` do `Dockerfile` pelo novo.
3. Rode `docker compose build`. Esse build é bem mais rápido que o primeiro.
4. Processe um arquivo normalmente.

Não precisa apagar os modelos. Se a versão nova usar pesos novos, eles são baixados sozinhos.
Depois, se quiser liberar espaço, apague os `.pt` antigos de `models\torch\hub\checkpoints`.

## Estrutura da pasta
| Caminho | Para que serve |
|---|---|
| `DepthPro2.bat`, `vram-monitor.ps1` | launcher de um clique e o monitor de VRAM |
| `Dockerfile`, `docker-compose.yml` | configuração do Docker |
| `build.ps1`, `test-gpu.ps1` | build da imagem, teste da GPU no Docker |
| `input` | arquivos a processar |
| `output` | resultados |
| `models` | modelos baixados |

## Parar / limpar
Cada execução é um container descartável (`--rm`). Nada fica rodando em segundo plano.
Para remover a imagem construída, rode `docker image rm depthpro2:local`.

## Observações
- Esta é uma configuração Docker da comunidade, não uma imagem oficial da Apple.
- A Apple licencia os pesos do modelo só para pesquisa não comercial. Veja [Licença](#licença).

## Licença

- **Código do Depth Pro 2** (Apple): não está incluído neste repositório. O `Dockerfile` baixa o código
  do repositório oficial da Apple, no commit fixado, durante o build da imagem no seu PC. O código está sob a licença da
  Apple, no arquivo
  [`LICENSE`](https://github.com/apple-aiml-research/ml-depth-pro-2/blob/main/LICENSE) do
  repositório oficial.
- **Pesos do modelo** (Apple): não são redistribuídos aqui. A CLI baixa os pesos da CDN oficial da
  Apple para a sua pasta `models`. Estão sob a Apple Machine Learning Research Model license
  ([`LICENSE_MODEL`](https://github.com/apple-aiml-research/ml-depth-pro-2/blob/main/LICENSE_MODEL)),
  que permite **apenas pesquisa científica não comercial e uso acadêmico**. Todo depth map gerado
  por este setup vem desses pesos, então leia o `LICENSE_MODEL` antes de qualquer outro uso.

Este projeto é independente e não é afiliado, patrocinado nem endossado pela Apple.

## Créditos

O Depth Pro 2 é da Apple ML Research:
[Depth Pro 2: Sharp and Temporally Consistent Metric Monocular Depth](https://arxiv.org/abs/2611.26603)
· [código oficial](https://github.com/apple-aiml-research/ml-depth-pro-2).

```bibtex
@article{DepthPro2:2026:arxiv,
  title   = {Depth Pro 2: Sharp and Temporally Consistent Metric Monocular Depth},
  author  = {Peiyun Hu and Marko Mihajlovic and Lyndon Duong and Lahav Lipson and Wei Dong and Ama{\"e}l Delaunoy and Stephan R. Richter and Vladlen Koltun},
  journal = {arXiv preprint arXiv:2611.26603},
  year    = {2026}
}
```

Também usados:

- [Docker](https://www.docker.com/) / Docker Desktop com backend WSL2 e suporte a GPU NVIDIA.
- [PyTorch](https://pytorch.org/), instalado pelas dependências do pacote oficial.
- [uv](https://github.com/astral-sh/uv), usado no `Dockerfile` para instalar o pacote.
- Imagem de exemplo CUDA `nbody` da NVIDIA (`nvcr.io/nvidia/k8s/cuda-sample`), usada pelo `test-gpu.ps1`.
