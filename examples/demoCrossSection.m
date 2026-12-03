function fig = demoCrossSection()
%DEMOCROSSSECTION Open the cross-section with three fictional solver outputs.
[outputs,~,power] = demoOutputTables();
fig = app(outputs,[],power);
tabs = findall(fig,'Type','uitab');
section = tabs(strcmp({tabs.Title},'Cross Section'));
group = section.Parent;
group.SelectedTab = section;
redraw = group.SelectionChangedFcn;
redraw(group,[]);
end
