# Geometry-aware neural operator audit

**Geometry-aware neural operator surrogates for external aerodynamics: physics-consistency,
OOD generalization and calibrated uncertainty on AirfRANS.**

This is an evaluation and methodology study. Three geometry-conditioning families (a kNN
graph network, an SDF-conditioned FNO in the GINO style, and a Transolver-style geometry
transformer) are audited with one shared protocol: force self-consistency, symmetry
residuals, multi-axis out-of-distribution splits, deep ensembles with split conformal
coverage, data-efficiency curves, and an uncertainty-driven active-learning loop verified
against independent Ansys Fluent RANS cases.

**Headline result: the force integration reproduces the dataset's own drag to a median relative error of 3.3e-4 over all 1000 airfoils, a plain ridge regression already ranks designs by drag with a Spearman correlation of 0.83 to 0.90 on every split, and the three neural surrogates reach 0.94 to 0.999. The gap over the simple baseline is smaller than usually reported.**

| Error against distribution shift | Conformal coverage against shift | Active learning checked in Fluent |
|---|---|---|
| ![Error vs shift](paper/figures/fig04_error_vs_shift.png) | ![Coverage vs shift](paper/figures/fig07_coverage_vs_shift.png) | ![Active learning verification](paper/figures/fig11_active_verify.png) |

The paper is in [`paper/`](paper/) (single- and two-column PDFs in `paper/pdf/`). The PDFs and
their figures are the author's; the code is MIT licensed.

## Status

Complete. The 3-model by 6-split core grid (400 epochs each), deep ensembles (K=5 for
Transolver and SDF-FNO, K=3 for the GNN) with split-conformal calibration, data-efficiency
curves (25 to 700 training simulations, 3 seeds), ablations, and the Ansys Fluent
verification leg (grid study, solver-offset replicas and the active-learning case set) have
all run. Every figure and table regenerates from the committed `results/` with
`scripts/make_figures.py`, `scripts/render_examples.py` and `scripts/make_tables.py`.
For the numbers and what they mean, read [docs/RESULTS.md](docs/RESULTS.md); for
background on the concepts, [docs/CONCEPTS.md](docs/CONCEPTS.md). The documentation
index is [docs/README.md](docs/README.md).

## Repository map

| Path | What lives there |
|---|---|
| [`paper/`](paper/) | The manuscript: single- and two-column builds, generated figures and tables ([paper/README.md](paper/README.md)) |
| [`docs/`](docs/) | Results, concepts, interfaces and dataset notes ([docs/README.md](docs/README.md)) |
| [`src/`](src/) | The library: data, geometry, physics, models, eval, UQ, active learning, viz ([src/README.md](src/README.md)) |
| [`scripts/`](scripts/) | Entry points: data prep, training, evaluation, UQ, Fluent collection, paper artifacts ([scripts/README.md](scripts/README.md)) |
| [`configs/`](configs/) | Per-model YAML and sweep specs ([configs/README.md](configs/README.md)) |
| [`results/`](results/) | Committed run metrics, UQ reports, active-learning outputs, Fluent campaign data ([results/README.md](results/README.md)) |
| [`data/splits/`](data/splits/) | The exact train/cal/test manifests behind every result (raw and processed data are not included) |
| [`fluent/`](fluent/) | The Fluent verification leg: mesh generator, journals, case outputs ([fluent/README.md](fluent/README.md)) |
| [`model_cards/`](model_cards/) | One card per architecture, generated from committed metrics |
| [`kaggle/`](kaggle/) | Free-tier cloud training drivers ([kaggle/README.md](kaggle/README.md)) |
| [`tests/`](tests/) | 449 CPU-only pytest tests |

## Setup

```bash
git clone https://github.com/cocomo069/geometry-aware-neural-operator-audit.git
cd geometry-aware-neural-operator-audit
uv venv --python 3.11 .venv
uv pip install --python .venv/Scripts/python.exe -r requirements.txt \
  --index-url https://download.pytorch.org/whl/cu126 --extra-index-url https://pypi.org/simple
.venv/Scripts/python.exe -m scripts.download_data      # AirfRANS (~10 GB)
.venv/Scripts/python.exe -m scripts.build_cache        # per-sim .npz cache
.venv/Scripts/python.exe -m pytest tests/              # all CPU
```

On Linux use `.venv/bin/python`. The cu126 PyTorch index is the one the study was run with
(Pascal GPU); see `requirements.txt`.

Train and evaluate:

```bash
.venv/Scripts/python.exe -m scripts.train --config configs/gnn.yaml split=full seed=0
.venv/Scripts/python.exe -m scripts.evaluate --run gnn_full_s0
```

## Data licences

AirfRANS data: ODbL-1.0 (not redistributed here; split manifests only). DrivAerNet++
(optional extension, not used for the reported results): CC BY-NC 4.0. The Fluent
verification set is described as CC BY 4.0 in the paper.

## License

MIT, see [LICENSE](LICENSE). The paper PDFs and their figures remain the author's.
