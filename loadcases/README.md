# Load cases

Make one subfolder per load case, for example `Load Case 1`. Copy its
`results.mat` into that subfolder. The app checks the selected folder when
you open or reload it; it does not run the solver.

The MAT file contains two structures: `outputs` and `drifts`. Each has the
same three material field names, pointing to one timetable per material.
Each drift timetable keeps the column count and column order of its original
output timetable. It may rename the columns and use fewer time samples.
Optional MAT variables: `power` (original time-by-heater matrix in W) and
`waiverSeconds` (scalar seconds used by your external drift calculation).

Keep any Excel case overview here separately. It is not read by the app.
