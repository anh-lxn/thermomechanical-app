function names = heaterNames(c)
%HEATERNAMES Display names, with a fallback for older/custom configurations.
names = compose("H%d",1:size(c.heaters,1));
if isfield(c,'heaterNames')
    names = reshape(string(c.heaterNames),1,[]);
end
end
