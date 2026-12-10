# SMART-vege: rainfall-driven LAI dynamics for the SMART model

[![Open in MATLAB Online](https://www.mathworks.com/images/responsive/global/open-in-matlab-online.svg)](https://matlab.mathworks.com/open/github/v1?repo=steelpl/SMART-vege&file=example_smart_lai.m)

![SMART-vege overview: rainfall anomalies move daily LAI above or below its climatology](docs/smart_vege_overview.png)

*Synthetic example ([docs/make_readme_figure.m](docs/make_readme_figure.m)).
(a) One pixel, 2010-2011: when the 30-day mean rainfall is above (blue) or
below (brown) its monthly climatology, SMART-vege moves daily LAI above or
below the LAI climatology, LAI(t) = Lc(m) + k [P30(t) - Pc(m)] (linear model,
k = 0.29 calibrated on 2002-2009). (b) Correlation with observed LAI in
2010-2014 for 196 pixels: LAI climatology alone, the power model with k = 1
(raw), and the calibrated linear model.*

MATLAB code for the vegetation (leaf area index, LAI) parameterisation of the
Soil Moisture and Runoff simulation Toolkit (SMART), published in

> Kim, S., Ajami, H., & Sharma, A. (2020). Using remotely sensed information
> to improve vegetation parameterization in a semi-distributed hydrological
> model (SMART) for upland catchments in Australia. *Remote Sensing*, 12(18),
> 3051. https://doi.org/10.3390/rs12183051

If you use this code, please cite the paper above (see [How to cite](#how-to-cite)).

## Quick start

`example_smart_lai.m` runs the whole method on synthetic data (200 pixels,
daily, November 2002 to December 2014): it calibrates k for every pixel and
model on 2002-2009, applies it to 2010-2014, prints the correlation with the
observed LAI and saves `outputs/example_smart_lai.png`. It needs no toolbox
and no input data, and takes about 30 s including MATLAB start-up (11 s for
calibration and prediction).

**In the browser.** Click *Open in MATLAB Online* above, sign in with a
MathWorks account (a free account is enough), accept the clone of this
repository and run `example_smart_lai` in the Command Window. The free basic
version of MATLAB Online allows 20 hours a month, 15 minutes of continuous
computing and a 15-minute idle timeout, which is ample for the example.

**On a local MATLAB.**

```matlab
cd SMART-vege          % the cloned repository
example_smart_lai
```

Expected output (MATLAB R2025b):

```
model          median k   median R (cal)   median R (val)
raw               1.000            0.714            0.718
power             0.463            0.766            0.767
logistic          0.645            0.923            0.917
exponential       0.365            0.918            0.912
linear            0.565            0.926            0.921
```

The synthetic data come from `tests/make_synthetic.m`, which drives LAI
with the trailing 30-day rainfall, so the models that use that predictor
fit better than the power model, which uses monthly rainfall. The numbers
describe the synthetic data only, not the Australian results of the paper.
Real data (MODIS LAI, AWAP rainfall) are not distributed here; the
pipeline that uses them is described under [Usage](#usage).

LAI on each day (or month) is estimated from the mean monthly LAI
climatology and rainfall:

| model | LAI-hat |
|---|---|
| power (original) | `Lc(m) * (P / Pc(m))^k` |
| linear | `k * (P - Pc(m)) + Lc(m)` |
| logistic | `2 Lc(m) / (1 + exp(-k (P - Pc(m))))` |
| exponential | `Lc(m) / (1+k)^Pc(m) * (1+k)^P` |

`Lc(m)` and `Pc(m)` are the LAI and rainfall climatologies of calendar month
`m`; `P` is the monthly rainfall (power model) or the trailing 30-day mean
daily rainfall (other models, daily runs). LAI-hat is bounded to
`[0, 2 Lc(m)]`. For every pixel, `k` in `[0, 3]` minimises
`|1 - R| + 0.01 k^2`, where `R` is the Pearson correlation with MODIS LAI
(MCD15A2H) over the calibration period (Nov 2002 to Dec 2009); validation
covers 2010 to 2014.

This repository is a refactored, vectorised version of the 2018-2020 scripts.
The original scripts are kept unchanged in `legacy/`. See
[CHANGES.md](CHANGES.md) for the optimisations and for issues found in the
original code (rainfall stored with int16 saturation, inconsistent monthly
power formulation, cost-function behaviour when R is undefined).

## Layout

```
smart_setup.m               adds config/, src/, utils/ to the path
config/smart_config.m       paths, periods, model and solver settings
                            (machine-specific overrides: config/smart_config_local.m, git-ignored)
scripts/
  run_prepare_forcing.m     daily/monthly/climatology tensors on the LAI grid   (was g1)
  run_calibrate.m           k for each pixel and model                          (was h1, j1, j1_Raijin)
  run_predict.m             LAI-hat tensors                                     (was h2, j2)
  run_metrics.m             R, MSE, N against MODIS LAI                         (was h3, j3)
  run_export_lai_hat_maps.m daily LAI-hat GeoTIFFs                              (was k3)
src/                        vectorised building blocks (smart_*.m)
utils/                      Cal_NSE, Cal_RMSE, Cal_MSE, corr_rtest, csvwrite_with_headers
legacy/                     published scripts, unchanged
  preprocessing/            catchment DEM/LC/soil/climate-zone inputs and SMART input files (a-f)
  core/                     calibration and evaluation (g-k, opt_k_*)
  plotting/                 figures (h4, j4, k2)
  helpers/                  small helper functions used by the legacy scripts
tests/                      unit tests against the published code, benchmark
docs/                       README figure and the script that draws it
```

## Usage

```matlab
run('<repo>/smart_setup.m')
edit config/smart_config.m          % or create config/smart_config_local.m
run scripts/run_prepare_forcing.m   % once, from the raw daily GeoTIFFs
run scripts/run_calibrate.m         % set period / timescale at the top
run scripts/run_predict.m
run scripts/run_metrics.m
```

Outputs use the published file and variable names
(`beta_opt_results_hrs_WRR_<fType>_daily.mat`, `LAI_daily_hat_val<fType>.mat`,
`LAI_daily_Metric_val<fType>.mat`), so the legacy plotting and SMART-input
scripts can read them. The fType codes differ between timescales; see
`smart_model_name`.

### Reproducing the published numbers

```matlab
cfg.storage.P = 'int16';                   % rainfall as published (saturates at 32.767 mm/day)
cfg.solver = 'fmincon';                    % published optimiser and cost function
cfg.monthlyZeroRainGuard = false;          % monthly runs only
cfg.legacy.monthlyPowerAnnualMeanP = true; % monthly LAI-hat as in h2
```

## Requirements

* **Example and core functions** (`example_smart_lai.m`, `src/`): MATLAB
  only, no toolbox. Tested with R2025b; `license('inuse')` after a fresh
  run of the example lists only `matlab`. `requiredFilesAndProducts` also
  names the Optimization and Parallel Computing toolboxes, because
  `smart_calibrate` contains the optional `fmincon` and `parfor` branches;
  neither is called with the default settings.
* **Real-data pipeline** (`scripts/`): MATLAB R2021a or later with the
  Mapping Toolbox (`readgeoraster`, `geointerp`, `geographicGrid`,
  `geotiffwrite`).
* Optimization Toolbox only for `cfg.solver = 'fmincon'` (reproducing the
  published optimiser; a clear error is raised without it); Parallel
  Computing Toolbox only for `cfg.useParallel`.
* Tests: tests that need the Statistics and Machine Learning, Optimization
  or Mapping Toolbox are skipped (reported as incomplete) when it is
  missing.
The legacy scripts additionally need TopoToolbox, `geotiffinterp`, `cbrewer`
and `FUN_GenDateList`, which are not included.

## Tests

```matlab
results = runtests('tests/test_smart.m')
run tests/benchmark_calibration.m
```

The tests compare the vectorised code with verbatim copies of the published
per-pixel code (`tests/reference/`) on synthetic data: LAI-hat for all models
and both timescales, correlation and MSE, and the calibrated k, R and J.

Results on MATLAB R2025b (Windows, 6 cores), 8 December 2026: 11/11 tests
pass. LAI-hat agrees with the published loops to 1e-10 relative. With
`cfg.solver = 'fmincon'` the optimum agrees with the published code within
fmincon's function tolerance (|dJ| <= 3.2e-7 on every well-posed pixel).
The default `golden` solver gives a J at most 1.9e-6 above `fmincon` and up
to 0.039 lower; both are local methods and J(k) is only piecewise smooth
(see CHANGES.md, section 4). On a computer without the Statistics,
Optimization or Mapping Toolbox the tests that need them are skipped.

Daily calibration over the full calibration period (2,618 days, synthetic
data, `tests/benchmark_calibration.m`):

| model | published code (s/pixel) | `fmincon` (s/pixel) | `golden` (s/pixel) | speed-up (published/golden) |
|---|---|---|---|---|
| power | 10.1 | 0.0084 | 0.0138 | ~730x |
| logistic | 11.3 | 0.0072 | 0.0062 | ~1800x |
| exponential | 10.7 | 0.0148 | 0.0228 | ~470x |
| linear | 11.8 | 0.0063 | 0.0076 | ~1550x |

k from `golden` differs from the published k by at most 2.4e-3 on these
pixels, with J equal to or lower than the published J. Times vary with
machine load (an earlier run on 6 December gave 6-10 s/pixel for the
published code).

## How to cite

Please cite the paper describing the method:

Kim, S., Ajami, H., & Sharma, A. (2020). Using remotely sensed information to
improve vegetation parameterization in a semi-distributed hydrological model
(SMART) for upland catchments in Australia. *Remote Sensing*, 12(18), 3051.
https://doi.org/10.3390/rs12183051

```bibtex
@article{Kim2020SMARTLAI,
  author  = {Kim, Seokhyeon and Ajami, Hoori and Sharma, Ashish},
  title   = {Using Remotely Sensed Information to Improve Vegetation Parameterization
             in a Semi-Distributed Hydrological Model ({SMART}) for Upland Catchments in Australia},
  journal = {Remote Sensing},
  year    = {2020},
  volume  = {12},
  number  = {18},
  pages   = {3051},
  doi     = {10.3390/rs12183051}
}
```

The SMART model itself is described in

Ajami, H., Khan, U., Tuteja, N. K., & Sharma, A. (2016). Development of a
computationally efficient semi-distributed hydrologic modeling application for
soil moisture, lateral flow and runoff simulation. *Environmental Modelling &
Software*, 85, 319-331. https://doi.org/10.1016/j.envsoft.2016.09.002

```bibtex
@article{Ajami2016SMART,
  author  = {Ajami, Hoori and Khan, Urooj and Tuteja, Narendra K. and Sharma, Ashish},
  title   = {Development of a computationally efficient semi-distributed hydrologic modeling
             application for soil moisture, lateral flow and runoff simulation},
  journal = {Environmental Modelling \& Software},
  year    = {2016},
  volume  = {85},
  pages   = {319--331},
  doi     = {10.1016/j.envsoft.2016.09.002}
}
```

An earlier version of the method was presented at MODSIM2017 (Kim, Ajami and
Sharma, "Incorporating an operational satellite-derived leaf area index into a
computationally efficient semi-distributed hydrologic modelling application
(SMART)"). The SMART model code is maintained separately by H. Ajami
(https://github.com/hooriajami/SMART); this repository contains only the LAI
parameterisation and its evaluation.

## Not included

Input data (MODIS LAI, AWAP rainfall, AWRA-L PET, MODIS land cover,
catchment shapefiles), manuscripts and reviews, superseded scripts
(`OLD_script`), and the third-party VIC/VIC-ASSIST folders, which these
scripts do not use.

## License

MIT License. See [LICENSE](LICENSE).
