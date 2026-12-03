function [loadCase,results] = syntheticExample()
%SYNTHETICEXAMPLE Run a normalized ramp without opening a desktop window.
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'src'));
c = tm.geometry.defaults();
loadCase = tm.loads.newCase("Synthetic hotspot",c);
weights = tm.loads.distribution(c,"Gaussian",2,[]);
loadCase.power = tm.loads.normalize(tm.loads.profile(loadCase.time,"ramp")*weights,350);
[loadCase,results] = tm.simulation.runCase(loadCase,tm.simulation.synthetic());
end
