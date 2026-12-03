function drift = driftResult(source,g,waiverTime,calculateDrift)
%DRIFTRESULT Adapt a user-supplied drift timetable for the history plot.
validateattributes(waiverTime,{'numeric'},{'scalar','real','finite','nonnegative'});
assert(isfield(source,'outputTimetable'),'Drift requires the original simulation timetable.');
original = source.outputTimetable;
tt = calculateDrift(waiverTime,original);
assert(istimetable(tt) && height(tt)>0,'The drift function must return a nonempty timetable.');
assert(width(tt)==width(original), ...
    'Drift output must keep all %d input columns in their original order (received %d).', ...
    width(original),width(tt));
rowTimes = tt.Properties.RowTimes;
if isdatetime(rowTimes)
    originalTimes = original.Properties.RowTimes;
    assert(isdatetime(originalTimes),'Return elapsed durations when the source uses elapsed durations.');
    rowTimes = rowTimes-originalTimes(1);
end
t = seconds(rowTimes(:));
validateattributes(t,{'numeric'},{'finite','real','nonnegative','column'});
assert(all(diff(t)>0),'Drift time samples must be strictly increasing.');
% Detect each channel in the original APDL table, then take the result from
% the same column index. A transformed variable name has no semantic role.
inputNames = string(original.Properties.VariableNames);
vars = lower(strtrim(inputNames));
rp = g.remotePoints.names(:,5).';
keys = ["dof:x,rp:"+rp; "dof:y,rp:"+rp; "dof:z,rp:"+rp];
u = zeros(numel(g.ids),3,numel(t));
for dim = 1:3
    [found,idx] = ismember(lower(keys(dim,:)),vars);
    if ~all(found)
        error('Missing displacement channel in the input timetable: %s',keys(dim,find(~found,1)));
    end
    values = tt{:,idx};
    validateattributes(values,{'numeric'},{'real','finite','size',[numel(t) numel(g.ids)]});
    u(:,dim,:) = reshape(values.',numel(g.ids),1,numel(t));
end
if source.sourceLengthUnit=="mm"
    u = u/1000;
end
drift = struct('time',t,'ids',g.ids,'xyz',g.xyz,'plane',g.plane,'frame',"global",'u',u);
drift.outputTimetable = tt;
drift.columnMap = table((1:width(tt)).',inputNames(:), ...
    reshape(string(tt.Properties.VariableNames),[],1), ...
    'VariableNames',{'Index','InputName','OutputName'});
end
