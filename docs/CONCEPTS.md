# Concepts and terminology

Background for reading the paper and the code: the physical problem, the three
model families, the quantities the audit measures, and the terms used
throughout. The numbers are in [RESULTS.md](RESULTS.md), the engineering
contracts in [INTERFACES.md](INTERFACES.md) and the dataset conventions in
[DATA_NOTES.md](DATA_NOTES.md).

## 1. What the study asks

Neural surrogates predict the pressure on a wing surface in milliseconds instead
of the hours a CFD run takes, and they are usually ranked by average field
error. An engineer needs more than that:

1. Do the model's own outputs agree with each other? If the predicted surface
   pressure is integrated into a drag force, does it match the drag the model
   reports directly?
2. Does accuracy survive when the flow conditions or the shape family change
   (out-of-distribution generalisation)?
3. When the model reports uncertainty, is that uncertainty calibrated?

The paper builds a reproducible protocol that measures all three, applies it to
three model families on a public RANS dataset, and reports where each one
breaks. It is a measurement study, not a proposal for a better model.

## 2. The physical problem

- **RANS.** Reynolds-averaged Navier-Stokes equations solve for the mean flow
  and model the turbulence. The dataset uses the Spalart-Allmaras model.
- **Airfoil and NACA codes.** An airfoil is the cross-section of a wing. NACA
  4-digit and 5-digit codes describe two shape families with different
  parametrisations; the `shape5` split trains on one family and tests on the
  other.
- **Reynolds number (Re).** Speed times length over kinematic viscosity. The
  data spans roughly 2 to 6 million.
- **Angle of attack (AoA).** The tilt of the airfoil against the flow. At high
  angles the flow separates and the airfoil stalls, a change of regime that
  matters for the `aoa` split.
- **Lift and drag.** C_L is perpendicular to the freestream, C_D along it.

## 3. Neural operators and the three model families

A neural operator maps functions to functions, so in principle it is
independent of the discretisation. Here it learns a map from (geometry, flow
condition) to surface fields (pressure and wall shear stress).

- **M1, kNN graph network (GNN).** Each surface point is connected to its k
  nearest neighbours and a few rounds of message passing aggregate local
  information.
- **M2, SDF-conditioned FNO (GINO style).** A Fourier neural operator mixes
  information in Fourier space and needs a regular grid. The surface points are
  scattered onto a regular latent grid conditioned on a signed distance
  function (SDF), the FNO runs on that grid, and a decoder reads the result back
  at the surface points.
- **M3, Transolver-style geometry transformer.** Attention over all N points
  costs O(N^2). Physics attention groups the points into M learned slices,
  attends among the slices and scatters back, which costs O(NM).

All three are matched to roughly the same parameter budget and the same
training protocol, so differences reflect the geometry-conditioning approach
rather than model size.

## 4. What is measured

### Force self-consistency (FSC)

The surface pressure and wall shear stress a model predicts can be integrated
into lift and drag. The model also has a separate head that predicts the force
coefficients directly. FSC is the gap between the two. It needs no ground truth,
so it can also be computed on shapes without a reference solution.

### Out-of-distribution generalisation

Each model is tested on shifts away from the training distribution, one axis at
a time:

| Split | Meaning |
|---|---|
| `full` | In-distribution: train and test come from the same pool |
| `scarce` | Very little training data |
| `reynolds` | Test Reynolds numbers outside the training band |
| `aoa` | Test angles of attack outside the training range |
| `shape5` | Train on NACA 4-digit shapes, test on 5-digit shapes |
| `combined` | Shape family and Reynolds number shifted together |

### Calibrated uncertainty

- **Deep ensembles.** The same model is trained K times with different seeds;
  the spread between members is a cheap, heuristic uncertainty estimate.
- **Split conformal prediction.** A held-out calibration set turns any
  uncertainty score into an interval with a finite-sample coverage guarantee,
  provided calibration and test data are exchangeable. Under distribution shift
  that assumption fails, and the study measures how far coverage falls.

### Data efficiency and active learning

Data efficiency measures how accuracy scales with the number of training
simulations. The active-learning leg uses the models' uncertainty to choose new
airfoils, runs them in Ansys Fluent (a solver independent of the one that made
the training data) and checks whether the selected cases really were harder.

## 5. Terms used in the code and paper

- **Signed distance function (SDF).** Distance to the surface, negative inside
  the body and positive in the fluid.
- **Quadrature.** Numerical integration over the airfoil contour by summing
  value times a small length element. Force integration is quadrature on the
  surface points.
- **Relative L2 error.** The norm of (prediction minus truth) over the norm of
  truth.
- **Spearman rank correlation.** Measures whether a model orders designs
  correctly, independent of absolute error.
- **Normalisation.** Inputs and outputs are rescaled to zero mean and unit
  variance. The constants come only from the training list of each split, never
  from calibration or test data.
- **Symmetry residual.** A symmetric airfoil at +alpha and -alpha should produce
  mirrored flows; the residual measures the violation.
- **Grid convergence index (GCI).** A Richardson-extrapolation based estimate of
  discretisation uncertainty, used for the Fluent grid study.

## 6. Code layout

```
src/        data, geometry, physics, models, eval, uq, active, utils, viz
scripts/    build_cache, train, evaluate, sweep, run_uq, run_active, make_figures, make_tables
configs/    one YAML per model plus sweep specs
kaggle/     free-tier cloud training drivers
fluent/     Ansys Fluent verification pipeline
paper/      LaTeX sources, generated figures and tables
tests/      CPU-only pytest suite
```

`build_cache.py` turns the raw dataset into one `.npz` per airfoil. `train.py`
trains one model on one split, checkpoints every epoch and resumes cleanly.
`sweep.py` runs many training jobs in sequence and skips finished ones. The
evaluation harness scores every run into a fixed-format `metrics.json`, and
`make_figures.py` and `make_tables.py` build the paper's figures and tables from
those files. The `kaggle/` scripts run the same sweeps on a free GPU and chain
sessions together through per-epoch checkpoints.
