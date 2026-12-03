function c = readRemotePoints(file,c)
%READREMOTEPOINTS Attach an ANSYS remote point export to a pipe configuration.
fid = fopen(file,'rt','n','UTF-8');
assert(fid >= 0,'Cannot open the remote point CSV: %s',file);
cleanup = onCleanup(@() fclose(fid));
header = fgetl(fid);
assert(ischar(header),'The remote point CSV is empty.');
clear cleanup
delimiters = {',',';',sprintf('\t')};
[~,i] = max(cellfun(@(d) nnz(header==d),delimiters));
opts = detectImportOptions(file,'FileType','text','Delimiter',delimiters{i}, ...
    'VariableNamingRule','preserve','NumHeaderLines',0);
expected = ["Coordinate_Name","Coordinate_ADPL_Name","Named_Selection", ...
    "Remote_Point_Name","Remote_Point_ADPL_Name","Phi_deg","Radius_mm","X_mm","Y_mm","Z_mm"];
assert(isequal(reshape(strtrim(string(opts.VariableNames)),1,[]),expected), ...
    'The remote point CSV must have the ten documented columns in order.');
opts = setvartype(opts,'string');
opts.VariableNamesLine = 1;
opts.DataLines = [2 Inf];
opts.ExtraColumnsRule = 'error';
opts.ImportErrorRule = 'error';
t = readtable(file,opts);
assert(height(t)>0,'The remote point CSV has no data rows.');
raw = string(t{:,6:10});
v = str2double(replace(strtrim(raw),",","."));
bad = find(any(~isfinite(v),2) | v(:,2)<=0,1);
if ~isempty(bad)
    error('Invalid angle, radius or XYZ in CSV data row %d.',bad);
end
xyz = v(:,3:5)/1000;
assert(all(hypot(xyz(:,1),xyz(:,2))>0),'Remote points must lie off the pipe axis.');
[planes,~,group] = unique(xyz(:,3),'sorted');
theta = mod(atan2d(xyz(:,2),xyz(:,1)),360);
[~,order] = sortrows([group theta],[1 2]);
c.z = planes.';
c.angles = arrayfun(@(p) theta(group==p).',1:numel(planes),'UniformOutput',false);
c.remotePoints = struct('xyz',xyz(order,:),'plane',group(order), ...
    'names',string(t{order,1:5}),'degree',v(order,1),'radiusMM',v(order,2), ...
    'sourceRow',order);
tm.geometry.build(c);
end
