function g = validateInputs(material,t,p,c)
g = tm.geometry.build(c);
assert(isscalar(string(material)) && ismember(string(material),string(c.materials)), ...
    'Unknown material identifier.');
validateattributes(t,{'numeric'},{'real','finite','nonnegative','column','nonempty'});
assert(all(diff(t)>0),'Times must be strictly increasing.');
validateattributes(p,{'numeric'},{'real','finite','nonnegative','2d', ...
    'size',[numel(t),size(c.heaters,1)]});
assert(all(isfinite(sum(p,2))),'Total heating power must be finite.');
end
