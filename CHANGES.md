# Changes from the published scripts

The published scripts (2018-2020, Kim, Ajami and Sharma, Remote Sensing 2020)
are kept unchanged in `legacy/`. This file records what the refactored
pipeline changes, why, and how each change was verified.

## 1. Performance (no change in results)

| Step | Published code | Refactored code |
|---|---|---|
| Cost function, daily | per day: `datevec`, `num2str`, `datenum` string parsing, search of `DN_monthly`, window `nanmean`; repeated at every cost evaluation of every pixel | calendar indices computed once (`smart_time_index`); 30-day trailing mean by `movmean`; model evaluated as one array operation (`smart_lai_model`) |
| Correlation | `corr(...,'rows','pairwise')` per pixel | column-wise Pearson for a block of pixels (`smart_corr`), no toolbox |
| Optimiser | `fmincon` per pixel with `UseParallel = 1` nested inside `parfor`, which only adds overhead for a 1-D problem | `golden`: grid scan + golden-section search, all pixels of a block per step; `fminbnd` / `fmincon` kept as options |
| Data access | `A(row,col,:)` per pixel on rows x cols x T arrays (strided reads) | one gather per block of `cfg.chunkSize` pixels (`smart_pixels`) |
| Console output | five `disp` lines per pixel | one line per block |
| Monthly/daily, calibration/application/metrics | near-duplicate scripts (h1/j1/j1_Raijin, h2/j2, h3/j3) | one script per step with a `timescale` switch; HPC paths in `config/smart_config_local.m` |
| Forcing preparation | arrays grown in loops; full daily tensors converted to floating point for means and climatology | preallocated; monthly means, climatology and period means in one pass over months; optional `parfor` over days |

Measured speed-up: see `tests/benchmark_calibration.m` and the test log in
the README.

## 2. Issues found in the published code

These change results. Each is controlled by a configuration switch so the
published numbers can be reproduced.

1. **Rainfall saturated at 32.767 mm/day (g1).** Daily rainfall was stored as
   `int16(P*1000)`; MATLAB saturates at 32767, so every day above 32.767 mm
   was stored as 32.767 mm. Monthly rainfall, rainfall climatology and the
   period mean were then computed from the saturated daily values, which
   biases them low wherever heavy-rain days occur (tropical and coastal
   Australia in particular) and changes both the predictor and the
   calibrated k. The refactored code stores rainfall as `int32`
   (`cfg.storage.P`); `smart_encode` warns whenever any value saturates.
   Reproduce the published inputs with `cfg.storage.P = 'int16'`.

2. **Monthly power model: calibration and application differ (h1 vs h2).**
   `opt_k_Revision_monthly` calibrates `L = Lc(m)*(P/Pc(m))^k` with the
   monthly rainfall climatology `Pc(m)`, but `h2_cal_LAIhat_Revision_monthly`
   applies the calibrated k with the annual-mean rainfall `mean(Pc)` in the
   denominator (the `Pc(m)` line is commented out). The validation LAI-hat of
   the monthly power model therefore did not use the calibrated formulation.
   The refactored code uses `Pc(m)` in both steps;
   `cfg.legacy.monthlyPowerAnnualMeanP = true` reproduces h2. The daily
   scripts (j1, j2) are consistent.

3. **Interpolation method typo (g1).** `geotiffinterp(..., 'neraest')` was
   used for rainfall and PET. Whether the third-party `geotiffinterp`
   treated the misspelt option as nearest neighbour or fell back to its
   default could not be checked here (the function is not in the folder).
   The refactored code uses `geointerp(..., 'nearest')` explicitly.

4. **Missing dependency.** `FUN_GenDateList` is called by e1, f1, g1, h1, j1
   and k3 but is not in the project folder or on the MATLAB path. The
   refactored pipeline does not need it.

5. **Different fType codes for the two timescales.** fType 2-4 mean linear,
   logistic, exponential in the monthly scripts but logistic, exponential,
   linear in the daily scripts. The refactored code uses model names;
   `smart_model_name` converts both ways, and the legacy file names keep
   the published codes.

6. **Missing-data values in GeoTIFFs.** `geotiffread` does not convert a
   GeoTIFF missing-data value to NaN. If any input stored, for example,
   -9999 rather than NaN, it was encoded as a valid (saturated) value. The
   refactored reader sets the file's `MissingDataIndicator` to NaN.

7. **Undefined R is scored as a perfect fit (opt_k_Revision_*.m).** In
   `fun_cost`, `X = [1, M1]` is a row vector; when `M1` is NaN,
   `find(isnan(X))` returns row 1 and the whole row is deleted, `pdist` of
   the remaining 2 x 0 matrix returns 0, and J reduces to `0.01*k^2`, the
   lowest attainable value. `fmincon` then drives k to 0, so pixels without
   any valid LAI pair received k = 0 (with Mopt = NaN) rather than NaN, and
   any k at which R is undefined attracts the optimiser. The `golden` and
   `fminbnd` solvers treat an undefined R as J = Inf and return NaN for such
   pixels; `fmincon` mode reproduces the published behaviour.

8. **Monthly power model is discontinuous at k = 0 when a month has no
   rain.** `(0/Pc)^k` is 0 for any k > 0 but `0^0 = 1` at k = 0, so J(k) jumps
   at the lower bound. In the tests, the published `fmincon` run on a
   synthetic pixel stopped exactly at k = 0 (LAI-hat equal to the
   climatology, R = 0.945); with function values differing only by
   round-off it stopped at k = 1e-16 and then converged to k = 0.225
   (R = 0.920). The daily code avoided this by replacing zero monthly rain
   with 0.001; the monthly code did not. `cfg.monthlyZeroRainGuard = true`
   applies the same guard to monthly runs; `false` reproduces the published
   monthly code.

## 3. Behaviour of the solvers

* `fmincon` (option) reproduces the published optimiser and cost function,
  including item 7. On synthetic data its optimum matches the published
  code within fmincon's function tolerance (|dJ| <= 3.2e-7 observed on every
  well-posed pixel; tests).
* `golden` (default) scans k on a 0.05 grid over [0, 3] and refines the best
  grid cell to 1e-6. Its J is at most 1.9e-6 above the published `fmincon`
  solution on every tested pixel and often lower (up to 0.039); where J(k)
  has more than one local minimum it can find a better (lower J) k than
  `fmincon` started at k = 1, so k may differ from the published values on
  those pixels (see section 4).
* Other changes: climatology computed in double rather than single precision
  (differences of order 1e-7 relative).

## 4. MATLAB Online version (December 2026)

* `example_smart_lai.m`: worked example on synthetic data (calibration
  2002-2009, validation 2010-2014, 200 pixels), base MATLAB only, for the
  *Open in MATLAB Online* button.
* `tests/rand_gamma.m` replaces `gamrnd` (Statistics and Machine Learning
  Toolbox) in `tests/make_synthetic.m` (Marsaglia and Tsang 2000). Checked
  against `gamrnd` and the exact gamma CDF for shapes 0.3 to 7: means and
  variances within 1-2 % at n = 2e5; one-sample KS rejection rates at the
  5 % level over 20 seeds (0 to 10 %) are the same as those of `gamrnd`
  itself. The synthetic data therefore differ from the earlier version
  (same distribution, different random numbers); test and benchmark
  numbers were recomputed.
* `smart_calibrate` raises a clear error when `cfg.solver = 'fmincon'` is
  requested without the Optimization Toolbox. No fallback is substituted,
  because that option exists only to reproduce the published optimiser;
  the default `golden` solver needs no toolbox.
* Tests skip (assumption) rather than fail when the Statistics, Optimization
  or Mapping Toolbox is missing; the metrics test now compares with base
  MATLAB `corrcoef`.
* Test tolerances set to the optimisers' own tolerances: the `fmincon`
  reproduction test compares J to 1e-6 (fmincon's function tolerance; on
  the new synthetic data the published and refactored runs stop up to
  3.2e-7 apart in J, in both directions), and `golden` may be at most 1e-5
  above `fmincon` in J. J(k) is only piecewise smooth because of the
  clipping to [0, 2 Lc], and both methods are local: on one of 38 daily
  exponential pixels `golden` stopped 1.9e-6 above `fmincon`, while on
  others it is up to 0.039 (monthly linear) and 0.0036 (daily exponential)
  lower.
