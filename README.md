# Depth Pro 2 Docker (Windows + Docker Desktop + NVIDIA)

**English** | [Português (Brasil)](README.pt-BR.md)

Runs Apple's [Depth Pro 2](https://github.com/apple-aiml-research/ml-depth-pro-2) locally in a Docker
container, using your NVIDIA GPU. Works on images and videos, through the official `depth-pro-2` CLI.

## Example

https://github.com/user-attachments/assets/c105650c-7ffe-490d-bdf9-1d03d0f11a7e

## Prerequisites
- Windows 10/11 with a current NVIDIA driver.
- Docker Desktop using the WSL2 backend.

## Step by step (Docker already installed)
Docker builds an **image** once: Python, PyTorch and the Depth Pro 2 code (several GB).
Every run creates a temporary **container** from that image, processes the file and is removed
(`--rm`). Your files, results and model weights stay in the `input`, `output` and `models` folders.

1. **Download the project.** Clone it with `git clone https://github.com/gabrielaleluia/Docker-Depth-Pro2.git`, or download the ZIP and
   extract it to a folder without special characters, for example `C:\AI\depthpro2-docker`.
2. **Start Docker Desktop** and wait until it shows "Engine running". In
   *Settings → General*, "Use the WSL 2 based engine" must be on.
3. **Check the GPU.** Open a terminal (cmd or PowerShell) in the project folder and run
   `docker run --rm --gpus=all nvcr.io/nvidia/k8s/cuda-sample:nbody nbody -gpu -benchmark`
   (or `.\test-gpu.ps1`). You should see your GPU name and a benchmark result.
   If you get an error, update the NVIDIA driver and Docker Desktop before continuing.
4. **Build the image** (first time only, takes several minutes):
   `docker compose build` (or `.\build.ps1`). You can skip this step: `DepthPro2.bat` builds the
   image by itself when it doesn't exist.
5. **Process a file.** Double-click `DepthPro2.bat`, or drag an image/video onto it (see the next
   section). The first time each model is used, its weights are downloaded into `models`.
   Later runs load them from there.
6. **Get the results** in the `output` folder.

When you download a new version of this project, run `docker compose build` again.

## Quick start: DepthPro2.bat
Use `DepthPro2.bat` for the easiest way to run it. You don't need to open a terminal.

- **Drag and drop:** drop one or more images/videos onto `DepthPro2.bat`. Files outside `input` are copied there.
- **Double-click:** the files in `input` are listed with numbers. Type the number, or drag any file
  into the window. `0` quits.

What it does:
1. Starts Docker Desktop if it isn't running, and builds the image the first time.
2. Checks the file(s), then asks for the model (1 = S, 2 = B, 3 = L, 4 = H+).
3. For videos, asks whether to also save a 16-bit PNG and an NPZ for every frame. These take a lot of disk space.
4. Runs the model and prints a VRAM summary: peak VRAM of the task, peak total GPU VRAM, and time.
5. Offers **[C] Continue** (clears the screen and goes back to the list), **[O] Open output folder** or **[Q] Quit**.

The VRAM summary comes from `vram-monitor.ps1`, which must stay in the same folder as the .bat and
doesn't affect performance. "Task VRAM" is an estimate: other programs using the GPU at the same
time are included in it.

**Language:** the messages are in English or Portuguese, following the Windows display language.
To force a language, edit `set "LANG_FORCE="` near the top of the .bat (`en` or `pt`).

## Manual use
Build the image:
`docker compose build`

Image (put it in `input` first):
`docker compose run --rm depthpro2 predict -i /input/image.jpg -o /output -m depthpro2-s --save-png16 --save-npz`

Video:
`docker compose run --rm depthpro2 predict -i /input/video.mp4 -o /output -m depthpro2-s`

Add `--save-png16 --save-npz` to a video run only if you need per-frame files.

### PowerShell helper scripts
- `test-gpu.ps1`: checks GPU passthrough (the .bat doesn't check this, so run it if the GPU isn't found)
- `build.ps1`: rebuilds the image (the .bat only builds it when it doesn't exist yet)

## Models
| Model | Notes |
|---|---|
| `depthpro2-s` | smallest and fastest, 97 MB of weights |
| `depthpro2-b` | |
| `depthpro2-l` | |
| `depthpro2-h` | H+, largest (about 3.5 GB). May need more VRAM than a consumer GPU has |

## Outputs (in `output`)
| Input | File | Content |
|---|---|---|
| Image | `<name>-depth.png` | colored inverse depth |
| Image | `<name>-depth16.png` | 16-bit inverse depth |
| Image | `<name>-depth.npz` | `depth` in meters (float32) and `focallength_px` |
| Video | `<name>-depth.mp4` | colored depth video (plus per-frame PNG16/NPZ if requested) |

## Where the models are stored
Weights are downloaded the first time each model is used and are kept on your disk:
`models\torch\hub\checkpoints`

Delete those files to free space. They are downloaded again when needed.

**Don't want to keep the models on your PC?** Delete lines 6 to 8 of `docker-compose.yml`, the
`environment:` block with `TORCH_HOME`:

```yaml
    environment:
      # Pesos baixados da CDN da Apple ficam em models/torch/hub/checkpoints (persistem entre execucoes)
      - TORCH_HOME=/models/torch
```

The weights then stay inside the temporary container and are deleted with it when the run ends.
**Be aware:** every new run downloads the model again. That can take a while and uses a lot of
data, especially with H+ (about 3.5 GB). To go back, put the three lines back below `working_dir: /app`.

## Updating Depth Pro 2 and the models
The Depth Pro 2 version is pinned in the `ARG DEPTHPRO_COMMIT=...` line of the `Dockerfile`.

To see which version is installed:
`docker image inspect depthpro2:local --format "{{ index .Config.Labels \"depthpro2.commit\" }}"`

**To update:**
1. Get the new commit hash from the
   [official repository's commit list](https://github.com/apple-aiml-research/ml-depth-pro-2/commits/main).
2. Replace the hash in the `ARG DEPTHPRO_COMMIT=...` line of the `Dockerfile` with the new one.
3. Run `docker compose build`. This build is much faster than the first one.
4. Process a file as usual.

You don't need to delete the models. If the new version uses new weights, they are downloaded
automatically. Afterwards, to free space, delete the old `.pt` files in `models\torch\hub\checkpoints`.

## Folder layout
| Path | Purpose |
|---|---|
| `DepthPro2.bat`, `vram-monitor.ps1` | one-click launcher and its VRAM monitor |
| `Dockerfile`, `docker-compose.yml` | Docker configuration |
| `build.ps1`, `test-gpu.ps1` | build the image, check GPU passthrough |
| `input` | files to process |
| `output` | results |
| `models` | downloaded models |

## Stop / cleanup
Each run is a one-shot container (`--rm`). Nothing is left running in the background.
To remove the built image, run `docker image rm depthpro2:local`.

## Notes
- This is a community Docker setup, not an official Apple image.
- Apple licenses the model weights for non-commercial research use only. See [License](#license).

## License

- **Depth Pro 2 code** (Apple): not included in this repository. The `Dockerfile` downloads it from
  Apple's official repository, at the pinned commit, while it builds the image on your PC. The code is under Apple's license, in the
  [`LICENSE`](https://github.com/apple-aiml-research/ml-depth-pro-2/blob/main/LICENSE) file of the
  official repository.
- **Model weights** (Apple): not redistributed here. The CLI downloads them from Apple's official CDN
  into your `models` folder. They are released under the Apple Machine Learning Research Model license
  ([`LICENSE_MODEL`](https://github.com/apple-aiml-research/ml-depth-pro-2/blob/main/LICENSE_MODEL)),
  which permits **non-commercial scientific research and academic use only**. Every depth map this
  setup produces comes from those weights, so read `LICENSE_MODEL` before any other use.

This project is independent and is not affiliated with, sponsored or endorsed by Apple.

## Credits

Depth Pro 2 is by Apple ML Research:
[Depth Pro 2: Sharp and Temporally Consistent Metric Monocular Depth](https://arxiv.org/abs/2611.26603)
· [official code](https://github.com/apple-aiml-research/ml-depth-pro-2).

```bibtex
@article{DepthPro2:2026:arxiv,
  title   = {Depth Pro 2: Sharp and Temporally Consistent Metric Monocular Depth},
  author  = {Peiyun Hu and Marko Mihajlovic and Lyndon Duong and Lahav Lipson and Wei Dong and Ama{\"e}l Delaunoy and Stephan R. Richter and Vladlen Koltun},
  journal = {arXiv preprint arXiv:2611.26603},
  year    = {2026}
}
```

Also used:

- [Docker](https://www.docker.com/) / Docker Desktop with the WSL2 backend and NVIDIA GPU support.
- [PyTorch](https://pytorch.org/), installed by the official package's dependencies.
- [uv](https://github.com/astral-sh/uv), used in the `Dockerfile` to install the package.
- NVIDIA's `nbody` CUDA sample image (`nvcr.io/nvidia/k8s/cuda-sample`), used by `test-gpu.ps1`.
