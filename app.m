function fig = app(provider,units,power,driftFcn,settings)
%APP Launch the thermomechanical analysis desktop application.
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root,'src'));
if nargin == 0
    settings = studyConfig();
    config = tm.io.readRemotePoints(settings.remotePointsFile,tm.geometry.defaults());
    try
        [cases,provider] = tm.io.listStudyCases(settings.loadCasesFolder,config);
    catch problem
        errordlg(problem.message,'Load case folders');
        fig = [];
        return
    end
    fig = tm.gui.launch(provider,config,cases,settings);
    return
end
if nargin<5
    settings = struct();
end
pointsFile = fullfile(root,'remote_points.csv');
if isfield(settings,'remotePointsFile')
    pointsFile = settings.remotePointsFile;
end
if nargin>=4 && ~isempty(driftFcn)
    provider.driftFcn = driftFcn;
end
if isfield(provider,'models') && isfield(provider,'materials') && iscell(provider.models)
    provider = tm.simulation.materialProvider(provider);
end
config = tm.io.readRemotePoints(pointsFile,tm.geometry.defaults());
if ~isfield(provider,'run')
    driftFcn = [];
    if isfield(provider,'driftFcn')
        driftFcn = provider.driftFcn;
        provider = rmfield(provider,'driftFcn');
    end
    if nargin<2 || isempty(units)
        units = struct('length',"m",'temperature',"K",'angle',"rad");
    end
    if nargin<3
        power = [];
    end
    [provider,c] = tm.simulation.timetableProvider(provider,config,units,power);
    if ~isempty(driftFcn)
        provider.driftFcn = driftFcn;
    end
    fig = tm.gui.launch(provider,c.config,c,settings);
else
    if isfield(provider,'materials')
        config.materials = reshape(string(provider.materials),1,[]);
    end
    fig = tm.gui.launch(provider,config,[],settings);
end
end
