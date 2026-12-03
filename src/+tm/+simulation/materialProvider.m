function provider = materialProvider(config)
%MATERIALPROVIDER Route each material to a configured timetable-producing model.
names = reshape(strtrim(string(config.materials)),1,[]);
models = reshape(config.models,1,[]);
assert(~isempty(names) && all(~ismissing(names) & strlength(names)>0) && ...
    numel(unique(names))==numel(names),'Provide unique, nonempty material names.');
assert(iscell(models) && numel(models)==numel(names) && ...
    all(cellfun(@(model) isa(model,'function_handle'),models)), ...
    'Provide one model function handle per material, in the same order.');
units = struct('length',"m",'temperature',"K",'angle',"rad");
if isfield(config,'units')
    units = config.units;
end
id = "Material models";
if isfield(config,'id')
    id = string(config.id);
end
provider = struct('materials',names,'id',id,'linearZeroState',false,'run',@run);
if isfield(config,'driftFcn')
    provider.driftFcn = config.driftFcn;
end

    function r = run(material,t,p,c,initial)
        i = find(names==material,1);
        assert(~isempty(i),'No model configured for material %s.',material);
        g = tm.simulation.validateInputs(material,t,p,c);
        assert(isfield(g,'remotePoints'),'Material model outputs require remote_points.csv names.');
        model = models{i};
        tt = model(t,p,c,initial);
        assert(istimetable(tt) && height(tt)>0, ...
            'The model for %s must return a nonempty timetable.',material);
        rowTimes = tt.Properties.RowTimes;
        if isdatetime(rowTimes)
            rowTimes = rowTimes-rowTimes(1);
        end
        assert(isequal(seconds(rowTimes(:)),t), ...
            'The model for %s must return the requested time samples in seconds.',material);
        r = tm.simulation.timetableResult(tt,t,g,units);
    end
end
