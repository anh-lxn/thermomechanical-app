function [provider,c] = timetableProvider(outputs,config,units,power)
%TIMETABLEPROVIDER Read precomputed results for one immutable input snapshot.
arguments
    outputs (1,1) struct
    config (1,1) struct
    units (1,1) struct = struct('length',"m",'temperature',"K",'angle',"rad")
    power double = []
end
assert(isfield(config,'remotePoints'),'Timetable results require APDL names from remote_points.csv.');
materials = string(fieldnames(outputs)).';
assert(~isempty(materials),'Supply at least one material timetable.');
config.materials = materials;
c = tm.loads.newCase("Imported simulation outputs",config);
g = tm.geometry.build(config);
result = cell(1,numel(materials));
for j = 1:numel(materials)
    tt = outputs.(materials(j));
    assert(istimetable(tt) && height(tt)>0,'Output for %s must be a nonempty timetable.',materials(j));
    time = tt.Properties.RowTimes;
    if isdatetime(time)
        time = time-time(1);
    end
    t = seconds(time(:));
    if j==1
        c.time = t;
    else
        assert(isequal(c.time,t),'All material timetables must use the same time grid.');
    end
    result{j} = tm.simulation.timetableResult(tt,t,g,units);
end
if isempty(power)
    power = zeros(numel(c.time),size(config.heaters,1));
end
c.power = power;
snapshot = c;
provider = struct('id',"Timetable results (precomputed)",'linearZeroState',false,'run',@lookup);

    function r = lookup(material,t,p,cfg,initial)
        assert(isequaln(cfg,snapshot.config) && isequal(t,snapshot.time) && ...
            isequal(p,snapshot.power) && isempty(initial), ...
            'These timetables are precomputed for the original geometry, time grid and loads.');
        r = result{materials==material};
    end
end

