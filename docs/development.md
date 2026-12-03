# Implementation and verification

The model editor accepts cylindrical surface patches for heaters. Heater power transfers when the patch geometry is retained. Cross Section combines the enlarged XY plot, a locator with the pipe partitions, a native-sample time history and an unscaled point table.

## Desktop smoke check

On a machine with desktop MATLAB, launch `app`, select two different Z planes, and verify that the locator ring, point table and time history follow the selection. Play the animation and verify that the current-time marker moves without leaving old markers behind. Change only the magnification and verify that the time history and table stay unchanged. Change a heater in Load Configuration and verify that the cache clears before rerunning. Export a cross-section plot and run `runtests('tests')` from the project root.

Desktop and automated MATLAB execution remain pending.
