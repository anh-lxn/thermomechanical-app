function cfg = studyConfig()
%STUDYCONFIG Settings for the standalone results viewer.
root = fileparts(mfilename('fullpath'));
cfg.remotePointsFile = fullfile(root,'remote_points.csv');
cfg.loadCasesFolder = fullfile(root,'loadcases'); % One results.mat per subfolder

% Units of your solver's Timetables; the demo always uses m, K and rad.
cfg.units = struct('length',"m",'temperature',"K",'angle',"rad");
% The time grid and material names come from each results.mat.
cfg.magnification = 5000;
cfg.animationStep = 0;                % 0 = every stored sample
cfg.endTime = Inf;                     % Inf = last available sample
end
