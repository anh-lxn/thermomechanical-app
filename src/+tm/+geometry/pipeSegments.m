function segments = pipeSegments(c)
%PIPESEGMENTS Preview of the mantle partitions [angleStart angleEnd zStart zEnd].
segments = zeros(0,5);
if ~isfield(c,'centeredAxial') || ~c.centeredAxial
    return
end
ends = tm.geometry.axialBounds(c);
cut = 0.115;
r = c.innerDiameter/2;
xCut = -r + 0.150;
if ends(2)<=cut || xCut>=0
    return
end
z = [ends(1) -cut 0 cut ends(2)];
for j = 1:4
    a = 0:90:360;
    if j==4
        edge = acosd(xCut/r);
        % The negative-X arc remains one patch across y = 0.
        a = [0 90 edge 360-edge 270 360];
    end
    for k = 1:numel(a)-1
        special = j==4 && r*cosd(mean(a(k:k+1)))<xCut;
        if special
            % Uniform arc lengths, not uniform projected Y distances.
            arcEdges = linspace(a(k),a(k+1),10);
            axialEdges = linspace(z(j),z(j+1),6);
            for row = 1:5
                for col = 1:9
                    segments(end+1,:) = [arcEdges(col:col+1) axialEdges(row:row+1) 1];
                end
            end
        else
            segments(end+1,:) = [a(k:k+1) z(j:j+1) 0];
        end
    end
end
end
