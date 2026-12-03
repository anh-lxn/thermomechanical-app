# Simulation provider contract

Call `app(provider)` with a scalar structure containing these fields.

| Field | Contract |
|---|---|
| `id` | Nonempty string scalar or character vector identifying the implementation and version. Change it when code, coefficients, or backend dependencies change. |
| `run` | Function handle accepting `(material, time, power, config, initial)` and returning a scalar result structure. |
| `linearZeroState` | Scalar logical. Set true only when the displacement response is linear in power, and empty initial conditions mean a zero-displacement, unforced baseline. |

The provider receives a material identifier from `config.materials`, a strictly increasing nonnegative `T×1` time vector in seconds, and a nonnegative `T×H` power matrix in watts. Each column maps to a heater in configuration order. `initial` is either empty or a provider-specific value that can be saved and compared with `isequaln`. The app uses empty initial conditions in newly created cases. A provider adapter should define time interpolation, initial-state conventions, and solver tolerances.

Configuration defines the positive pipe length and diameters in metres, `P` ascending plane positions `z`, one angle vector per plane in degrees, `H×4` heater geometry rows `[centerAngle, angularWidth, zStart, zEnd]`, and the ordered material names. Call `tm.geometry.build(config)` for the canonical point order. Angles are wrapped and sorted within each plane. Point counts can vary by plane.

## Required result fields

The default configuration orders its 61 power columns as `HL_Z1_S1` through `HL_Z4_S4` (zone first, then segment), followed by `HL_HEAT_R01_C01` through `HL_HEAT_R05_C09` (increasing axial row, then increasing Y within each row). The corresponding column identifiers are in `config.heaterNames`. Zone 4 quadrant loads and patch loads are independent and overlap geometrically.

For imported CSV geometry, `g.xyz` contains the exact converted coordinates. In canonical order, `g.remotePoints.names(:,5)` holds the remote point APDL names and `g.remotePoints.sourceRow` maps each point to its one-based CSV data row. Use either mapping to reorder external solver results before returning them.

| Field | Shape and interpretation |
|---|---|
| `time` | `T×1`, matches the request exactly. |
| `ids` | `N×1`, canonical point identifiers. |
| `xyz` | `N×3`, nominal global `[x,y,z]` in metres. |
| `plane` | `N×1`, one-based axial plane assignments. |
| `u` | `N×3×T`, translations in metres in the declared frame. MATLAB may omit the singleton time dimension. |
| `frame` | `"global"` or `"local"`. |
| `rotation` | Required for local results. `3×3×N` proper orthonormal rotations, one fixed rotation per point. Columns are local basis vectors expressed in global coordinates. |
| `units` | Structure with `length = "m"` and `time = "s"`. Add `temperature = "K"` with temperature data. |
| `temperature` | Optional `N×T` absolute temperature, or empty. |

Results use the geometry service's exact coordinates and IDs so selections and case comparisons map deterministically. Provider schema validation is centralized in `tm.simulation.validateResult`.

Cache keys contain geometry, time, heater powers, initial conditions, and provider version. Results are indexed by material inside that key so adding a material only computes that material. Case names and descriptions are metadata. Project and result files preserve provider data as returned. Comparisons consume cached data only.

The synthetic provider applies a first-order temporal filter with fictitious material-dependent gain and time constant. Heater location, width, and axial span drive smooth spatial weights and harmonic response. Axial displacement and translation are independently synthesized. All runs start with a zero effective thermal load at the first time sample. Temperature is illustrative and has an absolute baseline. The linearity declaration applies to displacement.

Study combinations are generated incrementally and written to disk. The MATLAB UI can cancel between combinations or between individual heater calls in a sensitivity analysis. A synchronous provider call must return before cancellation can be processed. Blank or zero-power distributions cannot be normalized to a positive target, so these combinations report an error and the study proceeds.
