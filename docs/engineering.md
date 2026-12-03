# Engineering definitions

## Coordinates and physical displacements

The undeformed pipe axis is global z, with its ends at `-length/2` and `+length/2` for the default configuration (`centeredAxial = true`). Legacy configurations retain their ends at 0 and `length`. For nominal radius `r₀`, a point at angle θ and axial plane z has global position `x₀ = [r₀ cos θ, r₀ sin θ, z]`. Angles are positive from x toward y. Global displacements are `u = R u_local` for local provider data. Each matrix is a proper rotation whose columns give the local Cartesian basis.

Components relative to the original pipe axis are `uᵣ = uₓ cos θ + uᵧ sin θ`, `uθ = −uₓ sin θ + uᵧ cos θ`, and `u_z`. The radial and tangential projections include rigid translation relative to the original axis. Maximum total displacement is the maximum pointwise Euclidean norm across all planes at the selected time. Maximum radial and axial displacement are maxima of the absolute components. The axial profile reports maximum total displacement within each plane. The time history reports the selected plane's maximum total displacement at each native time.

## Plotting and excitation

Plot coordinates use `x_display = x₀ + magnification × u`. The cross section shows global xy of the selected original plane, regardless of deformed z. Dashed segments interpolate between measured locations in original angular order. The 3D surfaces connect periodic resampled rings via a synthetic mesh. Markers are sample positions. These reconstructions provide visual interpolation of point data. They do not represent a finite element mesh or simulated outer wall.

Total heating power is the sum of independent heater columns at each time sample. Distribution normalization scales the entire matrix by target power divided by its maximum row sum, preserving the temporal shape. Linear gradients follow heater row order. Hotspot and Gaussian weights depend on wrapped angular and axial distance from the first selected heater. Random weights are sampled when applied or when a study template is built, then the explicit resulting power matrix is saved.

