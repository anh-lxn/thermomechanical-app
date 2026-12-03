function g = build(c)
%BUILD Canonical points ordered by plane index, then wrapped angle.
validateattributes(c.innerDiameter,{'numeric'},{'real','finite','scalar','positive'});
validateattributes(c.outerDiameter,{'numeric'},{'real','finite','scalar','>',c.innerDiameter});
validateattributes(c.length,{'numeric'},{'real','finite','scalar','positive'});
bounds = tm.geometry.axialBounds(c);
validateattributes(c.z,{'numeric'},{'real','finite','vector','nonempty','>=',bounds(1),'<=',bounds(2)});
assert(all(diff(c.z)>0),'Measurement plane positions must be strictly increasing.');
assert(iscell(c.angles) && numel(c.angles)==numel(c.z),'Provide one angle vector per plane.');
validateattributes(c.heaters,{'numeric'},{'real','finite','2d','ncols',4,'nonempty'});
h = c.heaters;
heaterNames = tm.geometry.heaterNames(c);
assert(numel(heaterNames)==size(h,1) && all(~ismissing(heaterNames)) && ...
    all(strlength(heaterNames)>0) && numel(unique(heaterNames))==size(h,1), ...
    'Provide one unique name per heater.');
assert(all(h(:,2)>0 & h(:,2)<=360 & h(:,3)>=bounds(1) & h(:,4)<=bounds(2) & h(:,4)>h(:,3)), ...
    'Invalid heater width or axial bounds.');
names = string(c.materials);
assert(isvector(names) && ~isempty(names) && all(~ismissing(names)) && ...
    all(strlength(strtrim(names))>0) && numel(unique(names))==numel(names), ...
    'Material names must be nonempty and unique.');
g.xyz = zeros(0,3);
g.theta = zeros(0,1);
g.plane = zeros(0,1);
for p = 1:numel(c.z)
    validateattributes(c.angles{p},{'numeric'},{'real','finite','vector'});
    a = sort(mod(c.angles{p}(:),360))*pi/180;
    assert(numel(a)>=3 && numel(unique(a))==numel(a),'Each plane needs at least three distinct angles.');
    r = c.innerDiameter/2;
    if isfield(c,'remotePoints')
        xyz = c.remotePoints.xyz(c.remotePoints.plane==p,:);
        assert(size(xyz,1)==numel(a) && all(xyz(:,3)==c.z(p)), ...
            'Imported remote points must match the configured planes.');
    else
        xyz = [r*cos(a), r*sin(a), repmat(c.z(p),numel(a),1)];
    end
    g.xyz = [g.xyz; xyz];
    g.theta = [g.theta; a];
    g.plane = [g.plane; repmat(p,numel(a),1)];
end
g.ids = (1:size(g.xyz,1)).';
if isfield(c,'remotePoints')
    g.remotePoints = c.remotePoints;
end
end
