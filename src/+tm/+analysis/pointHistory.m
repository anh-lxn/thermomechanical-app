function [values,ids,angles] = pointHistory(r,plane,component)
%POINTHISTORY Signed displacement at every selected point and native time.
use = r.plane==plane;
ids = r.ids(use);
xyz = r.xyz(use,:);
angles = mod(atan2d(xyz(:,2),xyz(:,1)),360);
values = zeros(numel(r.time),numel(ids));
for k = 1:numel(r.time)
    u = tm.coordinates.globalDisplacement(r,k);
    if component<=3
        values(k,:) = u(use,component).';
    else
        radial = tm.coordinates.cylindrical(xyz,u(use,:));
        values(k,:) = radial(:,component-3).';
    end
end
end
