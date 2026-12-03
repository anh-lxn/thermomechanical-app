function r = timetableResult(tt,t,g,units)
names = g.remotePoints.names;
rp = names(:,5).';
sens = names(:,2).';
assert(all(~ismissing(rp) & strlength(rp)>0) && all(~ismissing(sens) & strlength(sens)>0), ...
    'Every CSV point must have remote point and coordinate ADPL names.');
vars = lower(strtrim(string(tt.Properties.VariableNames)));
assert(numel(unique(vars))==numel(vars),'Duplicate timetable column names after case normalization.');
keys = ["dof:x,rp:"+rp; "dof:y,rp:"+rp; "dof:z,rp:"+rp; ...
        "dof:rx,rp:"+rp; "dof:ry,rp:"+rp; "dof:rz,rp:"+rp; ...
        "dof:temperature,sens:"+sens];
[found,index] = ismember(lower(keys),vars);
missing = find(~found,1);
if ~isempty(missing)
    error('Missing timetable variable: %s',keys(missing));
end
n = numel(g.ids);
v = zeros(height(tt),7,n);
for k = 1:7
    data = tt{:,index(k,:)};
    validateattributes(data,{'numeric'},{'real','finite','size',[height(tt) n]});
    v(:,k,:) = reshape(data,height(tt),1,n);
end
u = permute(v(:,1:3,:),[3 2 1]);
rot = permute(v(:,4:6,:),[3 2 1]);
temp = reshape(v(:,7,:),height(tt),n).';
switch string(units.length)
    case "m"
    case "mm", u = u/1000;
    otherwise, error('Translation unit must be m or mm.');
end
switch string(units.angle)
    case "rad"
    case "deg", rot = deg2rad(rot);
    otherwise, error('Rotation unit must be rad or deg.');
end
switch string(units.temperature)
    case "K"
    case "C", temp = temp+273.15;
    otherwise, error('Temperature unit must be K or C.');
end
r = struct('time',t,'ids',g.ids,'xyz',g.xyz,'plane',g.plane,'frame',"global", ...
    'u',u,'rotations',rot,'temperature',temp, ...
    'units',struct('length',"m",'time',"s",'angle',"rad",'temperature',"K"));
r.outputTimetable = tt;
r.sourceLengthUnit = string(units.length);
end
