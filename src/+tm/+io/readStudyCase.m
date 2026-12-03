function c = readStudyCase(entry,units)
%READSTUDYCASE Validate and load the selected case, without running a solver.
file = fullfile(entry.studyFolder,'results.mat');
assert(isfile(file),'Expected result file not found: %s',file);
try
    data = load(file);
    assert(isfield(data,'outputs') && isscalar(data.outputs) && isstruct(data.outputs) && ...
        isfield(data,'drifts') && isscalar(data.drifts) && isstruct(data.drifts) && ...
        numel(fieldnames(data.outputs))==3 && ...
        isequal(sort(fieldnames(data.outputs)),sort(fieldnames(data.drifts))), ...
        'Expected outputs and drifts with the same three material field names.');
    materialNames = fieldnames(data.outputs);
    for k = 1:numel(materialNames)
        name = materialNames{k};
        data.outputs.(name) = asTimetable(data.outputs.(name));
        data.drifts.(name) = asTimetable(data.drifts.(name));
    end
    power = [];
    if isfield(data,'power')
        power = data.power;
    end
    [source,c] = tm.simulation.timetableProvider(data.outputs,entry.config,units,power);
    [c,~] = tm.simulation.runCase(c,source);
    g = tm.geometry.build(c.config);
    c.id = entry.id;
    c.name = entry.name;
    c.studyFolder = entry.studyFolder;
    c.powerKnown = ~isempty(power);
    c.storedWaiver = NaN;
    if isfield(data,'waiverSeconds')
        validateattributes(data.waiverSeconds,{'numeric'},{'scalar','real','finite','nonnegative'});
        c.storedWaiver = data.waiverSeconds;
    end
    for j = 1:numel(c.cache.materials)
        raw = c.cache.results{j};
        stored = data.drifts.(c.cache.materials(j));
        raw.storedDrift = tm.simulation.driftResult(raw,g,0,@(~,~) stored);
        c.cache.results{j} = raw;
    end
    c = orderfields(c,entry);
catch problem
    error('Could not load %s:\n%s',file,problem.message);
end
end

function tt = asTimetable(value)
if istimetable(value)
    tt = value;
    return
end
% The bundled portable sample stores numeric data and is converted on load.
assert(isstruct(value) && isscalar(value) && isfield(value,'format') && ...
    strcmp(value.format,'tm-demo-timetable-v1') && ...
    all(isfield(value,{'timeSeconds','variableNames','values'})), ...
    'Every material entry must be a timetable (or the bundled portable demo format).');
names = reshape(cellstr(string(value.variableNames)),1,[]);
tt = array2timetable(value.values,'RowTimes',seconds(value.timeSeconds(:)), ...
    'VariableNames',names);
end
