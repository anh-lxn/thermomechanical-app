function validateResult(r,t,g)
n = numel(g.ids);
assert(isequal(r.time,t) && isequal(r.ids,g.ids) && isequal(r.plane,g.plane) ...
    && isequal(r.xyz,g.xyz),'Provider returned inconsistent point or time metadata.');
assert(size(r.u,1)==n && size(r.u,2)==3 && size(r.u,3)==numel(t) && ndims(r.u)<=3, ...
    'Displacement must have dimensions N-by-3-by-T.');
validateattributes(r.u,{'numeric'},{'real','finite'});
assert(strcmp(r.units.length,'m') && strcmp(r.units.time,'s'),'Expected metres and seconds.');
switch string(r.frame)
    case "global"
    case "local"
        validateattributes(r.rotation,{'numeric'},{'real','finite'});
        assert(size(r.rotation,1)==3 && size(r.rotation,2)==3 && ...
            size(r.rotation,3)==n && ndims(r.rotation)<=3,'Expected 3-by-3-by-N rotations.');
        for i = 1:n
            R = r.rotation(:,:,i);
            assert(norm(R.'*R-eye(3),'fro')<1e-8 && abs(det(R)-1)<1e-8, ...
                'Local rotation must be a proper orthonormal matrix.');
        end
    otherwise
        error('Unknown displacement frame.');
end
if isfield(r,'temperature') && ~isempty(r.temperature)
    validateattributes(r.temperature,{'numeric'},{'real','finite','size',[n numel(t)]});
    assert(strcmp(r.units.temperature,'K'),'Expected temperature in kelvin.');
end
end
