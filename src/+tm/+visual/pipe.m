function pipe(ax,c,power,selected,onSelect,sectionPlane)
if nargin<4
    selected = [];
end
if nargin<5
    onSelect = [];
end
locator = nargin>=6;
cla(ax);
hold(ax,'on');
a = linspace(0,2*pi,100);
bounds = tm.geometry.axialBounds(c);
for r = [c.innerDiameter c.outerDiameter]/2
    surf(ax,repmat(r*cos(a),2,1),repmat(r*sin(a),2,1), ...
        repmat(bounds.',1,numel(a)),'FaceColor',[.58 .69 .77], ...
        'FaceAlpha',.15,'EdgeColor','none');
end
[angles,radii] = meshgrid(a,[c.innerDiameter c.outerDiameter]/2);
for z = bounds
    surf(ax,radii.*cos(angles),radii.*sin(angles),z*ones(size(angles)), ...
        'FaceColor',[.55 .67 .76],'FaceAlpha',.5,'EdgeColor','none');
end
if ~locator
    for z = c.z(:).'
        plot3(ax,c.innerDiameter/2*cos(a),c.innerDiameter/2*sin(a), ...
            z*ones(size(a)),':','Color',[.32 .42 .52]);
    end
end
segments = tm.geometry.pipeSegments(c);
showPartitions = (nargin==3 || locator) && ~isempty(segments);
if showPartitions
    drawPartitions(ax,c.outerDiameter/2,segments);
end
if locator
    z = c.z(sectionPlane);
    r = c.outerDiameter/2;
    highlight = [.80 .10 .13];
    plot3(ax,r*cos(a),r*sin(a),z*ones(size(a)), ...
        'Color',highlight,'LineWidth',3);
    g = tm.geometry.build(c);
    xyz = g.xyz(g.plane==sectionPlane,:);
    scatter3(ax,xyz(:,1),xyz(:,2),xyz(:,3),28,highlight,'filled', ...
        'MarkerEdgeColor',[1 1 1],'LineWidth',.6);
    title(ax,"z = "+replace(compose("%.3f",z),".",",")+" m");
end
r = c.outerDiameter*0.503;
names = tm.geometry.heaterNames(c);
heaterCount = size(c.heaters,1);
if showPartitions || locator
    heaterCount = 0;
end
for j = 1:heaterCount
    h = c.heaters(j,:);
    b = deg2rad(h(1)+linspace(-h(2)/2,h(2)/2,24));
    color = [.38 .54 .65];
    if power(j)>0
        color = [.96 .45 .16];
    end
    patch = startsWith(names(j),["HL_HEAT_","HL_PATCH_"]);
    rho = r;
    opacity = .72;
    if patch
        rho = r*1.003;
        if power(j)==0 && ~ismember(j,selected)
            opacity = .10;
        end
    end
    surface = surf(ax,repmat(rho*cos(b),2,1),repmat(rho*sin(b),2,1), ...
        repmat(h(3:4).',1,numel(b)),'FaceColor',color,'EdgeColor','none','FaceAlpha',opacity);
    label = gobjects(0);
    if ~patch || ismember(j,selected)
        label = text(ax,1.08*r*cosd(h(1)),1.08*r*sind(h(1)),mean(h(3:4)),names(j), ...
            'Color',[.09 .18 .27],'Interpreter','none');
    end
    if ismember(j,selected)
        edge = [b fliplr(b([1 end])) b(1)];
        z = [repmat(h(3),size(b)) h(4) h(4) h(3)];
        plot3(ax,1.003*r*cos(edge),1.003*r*sin(edge),z,'-','Color',[.09 .18 .27], ...
            'LineWidth',1.8,'HitTest','off');
        label.FontWeight = 'bold';
    end
    if ~isempty(onSelect)
        surface.ButtonDownFcn = @(~,~) onSelect(j);
        if ~isempty(label)
            label.ButtonDownFcn = @(~,~) onSelect(j);
        end
    end
end
if ~locator
    g = tm.geometry.build(c);
    scatter3(ax,g.xyz(:,1),g.xyz(:,2),g.xyz(:,3),9,[.12 .24 .36],'filled');
end
axis(ax,'equal');
axis(ax,'tight');
if locator
    view(ax,[1 1 1]);
    camup(ax,[0 1 0]);
    camproj(ax,'orthographic');
else
    view(ax,35,22);
end
grid(ax,'on');
xlabel(ax,'x (m)'); ylabel(ax,'y (m)'); zlabel(ax,'z (m)');
hold(ax,'off');
end

function drawPartitions(ax,r,segments)
ink = [.16 .30 .45];
for j = 1:size(segments,1)
    s = segments(j,:);
    a = linspace(s(1),s(2),40);
    x = r*cosd(a);
    y = r*sind(a);
    if s(5)
        surf(ax,[x;x],[y;y],repmat(s(3:4).',1,numel(a)), ...
            'FaceColor',[.95 .54 .18],'FaceAlpha',.65,'EdgeColor','none');
    end
    plot3(ax,[x fliplr(x) x(1)],[y fliplr(y) y(1)], ...
        [s(3)*ones(size(a)) s(4)*ones(size(a)) s(3)], ...
        'Color',ink,'LineWidth',1.25);
end
end
