# SMART-vege: rainfall-driven LAI dynamics for the SMART model

MATLAB code for the vegetation (leaf area index, LAI) parameterisation of the
Soil Moisture and Runoff simulation Toolkit (SMART), published in

> Kim, S., Ajami, H., & Sharma, A. (2020). Using remotely sensed information
> to improve vegetation parameterization in a semi-distributed hydrological
> model (SMART) for upland catchments in Australia. *Remote Sensing*, 12(18),
> 3051. https://doi.org/10.3390/rs12183051

If you use this code, please cite the paper above (see [How to cite](#how-to-cite)).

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

MATLAB R2021a or later with the Mapping Toolbox (`readgeoraster`,
`geointerp`, `geographicGrid`, `geotiffwrite`). Optimization Toolbox only for
`cfg.solver = 'fmincon'`; Parallel Computing Toolbox only for
`cfg.useParallel`. Statistics and Machine Learning Toolbox only for the tests.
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

Results on MATLAB R2025b (Windows, 6 cores), 6 December 2026: 11/11 tests
pass. LAI-hat agrees with the published loops to 1e-10 relative; with
`cfg.solver = 'fmincon'` the optimum agrees with the published code to
|dJ| < 1e-7 on every well-posed pixel; the default `golden` solver never
returns a higher J than `fmincon`.

Daily calibration over the full calibration period (2,618 days, synthetic
data, `tests/benchmark_calibration.m`):

| model | published code (s/pixel) | `fmincon` (s/pixel) | `golden` (s/pixel) | speed-up (published/golden) |
|---|---|---|---|---|
| power | 7.49 | 0.069 | 0.0117 | ~640x |
| logistic | 7.03 | 0.0091 | 0.0055 | ~1300x |
| exponential | 9.68 | 0.0134 | 0.0167 | ~580x |
| linear | 5.95 | 0.0040 | 0.0051 | ~1170x |

k from `golden` differs from the published k by at most 1.3e-3 on these
pixels, with J equal to or lower than the published J.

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
