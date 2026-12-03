# Thermomechanical Analysis

A native MATLAB desktop application for configuring heated pipes, visualizing measurement-point deflections, and comparing material and load responses. The bundled provider uses fictional materials and artificial responses for demonstration. It has no physical validation.

## Run

Extract the ZIP, open its project folder in MATLAB, and run `app`.
**Cross Section** is the only tab. Select a case at the top or use **Reload
case** after updating its data. Geometry comes from `remote_points.csv`;
`studyConfig.m` controls the case folder, units and display defaults.

The package ships with `loadcases/LC 01/results.mat`. The app reconstructs
three fictional output timetables and three drift timetables from it.
The sample is not a physical simulation or a drift algorithm.

For real results, create one subfolder per load case under `loadcases` and
save the three output timetables and their three separate drift timetables:

```matlab
caseFolder = fullfile('loadcases','LC 02');
mkdir(caseFolder)
outputs = struct('MaterialA',ttA,'MaterialB',ttB,'MaterialC',ttC);
drifts  = struct('MaterialA',driftA,'MaterialB',driftB,'MaterialC',driftC);
save(fullfile(caseFolder,'results.mat'),'outputs','drifts','-v7.3')
```

All six values can be native MATLAB timetables. Each drift timetable keeps
its input's column count and order (variable names may change). Optional
variables are `power` in W and `waiverSeconds`. The app checks files on
selection and reports missing or invalid results in a separate dialog. It
does not run an external solver. You can keep an Excel overview alongside
the case folders; the app does not read it.

In **Cross Section**, the pipe locator highlights the active Z plane.
The chart shows the chosen component over time, point by point. The
material and point checkboxes filter the displayed results. The
magnification affects only the XY plot.

## Tests

To connect live models, configure the material names and the corresponding
function handles in a single place:

```matlab
cfg.materials = ["Material 1","Material 2","Material 3"];
cfg.models = {@runModel1,@runModel2,@runModel3};
cfg.units = struct('length',"m",'temperature',"K",'angle',"rad");
app(cfg)
```

Each model function receives `(time,power,geometry,initial)` and returns one
timetable on the requested time grid with the APDL output columns. **Run active
case** evaluates all configured materials; the material checkboxes only filter
the results shown in Cross Section and do not change the simulation inputs.

For **Drift X / Y / Z**, set `cfg.driftFcn = @myDrift` before calling
`app(cfg)`. For precomputed material tables use `app(outputs,units,power,@myDrift)`.
The function signature is `drift = myDrift(waiverSeconds,outputTimetable)`.
It receives the original table for one material and may return fewer time
rows, but must keep the original elapsed-time reference and the same number
and order of data columns. It may rename every output column. The app maps
columns by their original index, so temperature, displacement and rotation
channels retain their association with the same points. The drift plot uses
the three displacement channels in the original displacement unit.
Without a callback, the app does not calculate drift.

To inspect fictional output timetables and open their results in the GUI:

```matlab
addpath examples
[outputs,preview,power] = demoOutputTables();
disp(preview)
app(outputs,[],power)
```

Or run `demoCrossSection` after `addpath examples` to open the demo directly
in **Cross Section**. **Play time history** replays the stored samples.
**Animation step (s)** skips samples to advance by at least the requested
simulation-time interval (0 shows every sample). **End (s)** to the right of
the slider caps the timeline and playback at the last stored sample at or
before that time. **Steady
state / last sample** selects the final frame and checks if every displayed
point's X/Y/Z components stayed within 0.01 µm across the last four samples.
The magnification affects the drawing only, never the displacement table.

`preview` is one point's seven output variables; each full material timetable has
1,008 output columns for the bundled 144 points. For real data, pass
`app(struct('MaterialA',ttA,'MaterialB',ttB,'MaterialC',ttC),units,power)`.
The timetables need the same duration row times (or datetimes converted to elapsed
seconds) and the APDL column names matching `remote_points.csv`; column order and
case do not matter. The adapter assumes global Cartesian translation and rotation
components. Default units are m, K and rad. For example, pass
`struct('length',"mm",'temperature',"C",'angle',"deg")` for alternative units.
`power` is the optional original time-by-heater matrix in watts; if omitted,
the load display uses zeros as placeholders, not as measured loads.
These are precomputed results, not a simulator for changed loads.

```matlab
results = runtests('tests');
assertSuccess(results)
```

MATLAB was unavailable in the development environment. The automated suite, app launch, interaction, and graphics exports await MATLAB runtime verification.

## Source layout

- `src/+tm/+gui` contains the desktop UI and model editor.
- `geometry`, `loads`, and `simulation` define geometry, excitation, caching, studies, and the provider contract.
- `coordinates`, `analysis`, and `visual` handle transformations, quantitative analysis, and plots.
- `io` handles project persistence and numerical export.
- [Engineering definitions](docs/engineering.md) document coordinates, metrics, and reconstruction assumptions.
- [Synthetic example](examples/syntheticExample.m) shows headless use of the provider.
- [Development plan and desktop smoke check](docs/development.md) record the implementation and verification steps.
