function sectionHistory(ax,results,names,plane,time,component,unit,excludedPoints)
%SECTIONHISTORY Plot native time samples for each point and material.
legend(ax,'off');
cla(ax);
hold(ax,'on');
labels = ["ΔX","ΔY","ΔZ","Radial","Tangential","Drift X","Drift Y","Drift Z"];
scales = [1 1e3 1e6 1e9 1e12];
factor = scales(strcmp(unit,{'m','mm','µm','nm','pm'}));
styles = {'-','--','-.',':'};
handles = gobjects(0,1);
for j = 1:numel(results)
    r = results{j};
    axisComponent = component;
    if axisComponent>5
        axisComponent = axisComponent-5;
    end
    [values,ids,angles] = tm.analysis.pointHistory(r,plane,axisComponent);
    palette = hsv(numel(ids))*.75;
    for p = reshape(find(~ismember(ids,excludedPoints)),1,[])
        line = plot(ax,r.time,factor*values(:,p), ...
            'LineStyle',styles{1+mod(j-1,numel(styles))}, ...
            'Color',palette(p,:),'LineWidth',1.2, ...
            'DisplayName',sprintf('P%d / %.0f°',ids(p),mod(round(angles(p)),360)));
        if j==1
            handles(end+1,1) = line;
        end
    end
end
xline(ax,time,':','Color',[.16 .20 .25],'LineWidth',1.5);
grid(ax,'on');
xlabel(ax,'Time (s)');
ylabel(ax,labels(component)+" ("+unit+")");
if isempty(results)
    title(ax,'No results for this plane');
elseif isempty(handles)
    title(ax,'No remote points selected');
else
    title(ax,labels(component)+" over time");
    if ~isempty(handles)
        legend(ax,handles,'Location','southoutside','NumColumns',4,'FontSize',8,'AutoUpdate','off');
    end
    styleKey = string(styles(1+mod(0:numel(names)-1,numel(styles))));
    subtitle(ax,strjoin(styleKey+" "+reshape(names,1,[]),"   "),'Interpreter','none');
end
hold(ax,'off');
end
