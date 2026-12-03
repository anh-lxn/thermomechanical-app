function section(ax,c,results,names,colors,k,p,scale,options,limit)
% cla leaves objects with hidden handles in place. Remove the previous
% frame's legend-excluded objects explicitly before redrawing.
frameTag = 'tm-section-frame';
delete(findall(ax,'Tag',frameTag));
cla(ax);
hold(ax,'on');
g = tm.geometry.build(c);
i = find(g.plane==p);
closed = [i;i(1)];
x = g.xyz;
r = c.innerDiameter/2;
a = linspace(0,2*pi,240);
plot(ax,r*cos(a),r*sin(a),'-','Color',[.45 .51 .58],'DisplayName','Original circle');
plot(ax,x(i,1),x(i,2),'+','Color',[.25 .30 .36],'DisplayName','Original samples');
for m = 1:numel(results)
    r = results{m};
    y = tm.coordinates.reconstruct(r,k,scale);
    plot(ax,y(closed,1),y(closed,2),'--','Color',colors(m,:), ...
        'HandleVisibility','off','Tag',frameTag);
    plot(ax,y(i,1),y(i,2),'o','MarkerSize',5,'Color',colors(m,:), ...
        'MarkerFaceColor',colors(m,:),'DisplayName',names(m));
    if options.vectors
        quiver(ax,x(i,1),x(i,2),y(i,1)-x(i,1),y(i,2)-x(i,2),0, ...
            'Color',colors(m,:),'HandleVisibility','off','Tag',frameTag);
    end
    if options.point>0
        q = options.point;
        plot(ax,y(q,1),y(q,2),'s','Color',colors(m,:),'MarkerSize',11, ...
            'LineWidth',1.5,'HandleVisibility','off','Tag',frameTag);
    end
end
if options.numbers
    for q = i.'
        text(ax,1.045*x(q,1),1.045*x(q,2),sprintf('%d',q), ...
            'FontSize',8,'HorizontalAlignment','center','Color',[.09 .18 .27]);
    end
end
axis(ax,'equal');
xlim(ax,[-limit limit]);
ylim(ax,[-limit limit]);
grid(ax,'on');
if options.axes
    xline(ax,0,':','HandleVisibility','off','Tag',frameTag);
    yline(ax,0,':','HandleVisibility','off','Tag',frameTag);
end
xlabel(ax,'Global x (m)'); ylabel(ax,'Global y (m)');
legend(ax,'Location','eastoutside','Interpreter','none');
title(ax,"z = " + replace(compose("%.3f",c.z(p)),".",",") + " m");
hold(ax,'off');
end
