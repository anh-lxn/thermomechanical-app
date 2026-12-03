function [heaters,names] = heatLoads(c)
%HEATLOADS Zone/segment loads followed by the independent patch loads.
segments = tm.geometry.pipeSegments(c);
bounds = tm.geometry.axialBounds(c);
z = [bounds(1) -0.115 0 0.115 bounds(2)];
heaters = zeros(16,4);
names = strings(1,16);
centers = [315 45 135 225];
for zone = 1:4
    for segment = 1:4
        i = 4*(zone-1)+segment;
        heaters(i,:) = [centers(segment) 90 z(zone:zone+1)];
        names(i) = sprintf('HL_Z%d_S%d',zone,segment);
    end
end
% Order the patch loads by increasing z, then increasing y.
patch = segments(segments(:,5)==1,:);
[~,order] = sortrows([patch(:,3), -patch(:,1)],[1 2]);
patch = patch(order,:);
heaters = [heaters; mean(patch(:,1:2),2) diff(patch(:,1:2),1,2) patch(:,3:4)];
for i = 1:size(patch,1)
    names(16+i) = sprintf('HL_HEAT_R%02d_C%02d',ceil(i/9),mod(i-1,9)+1);
end
end
