function fig = launch(provider,config,suppliedCase,settings)
validateattributes(provider.run,{'function_handle'},{'scalar'});
assert(isscalar(string(provider.id)) && strlength(string(provider.id))>0 && ...
    islogical(provider.linearZeroState) && isscalar(provider.linearZeroState), ...
    'Provider requires an identifier, run handle, and logical linearZeroState.');
precomputed = nargin>=3 && ~isempty(suppliedCase);
folderMode = precomputed && isfield(suppliedCase,'studyFolder');
if nargin<4
    settings = struct();
end
defaults = struct('time',(0:5:100).','totalPower',480,'magnification',5000, ...
    'animationStep',0,'endTime',Inf,'waiverTime',0);
settingNames = fieldnames(defaults);
for settingIndex = 1:numel(settingNames)
    if ~isfield(settings,settingNames{settingIndex})
        settings.(settingNames{settingIndex}) = defaults.(settingNames{settingIndex});
    end
end
validateattributes(settings.time,{'numeric'},{'vector','nonempty','real','finite','nonnegative'});
assert(all(diff(settings.time(:))>0),'Configured times must be strictly increasing.');
for settingKey = ["totalPower","magnification","animationStep","waiverTime"]
    validateattributes(settings.(settingKey),{'numeric'},{'scalar','real','finite','nonnegative'});
end
validateattributes(settings.endTime,{'numeric'},{'scalar','real','nonnegative','nonnan'});
if precomputed
    cases = suppliedCase;
else
    cases = tm.loads.newCase("Baseline heating",config);
    cases.time = settings.time(:);
    weights = double(startsWith(tm.geometry.heaterNames(config),"HL_Z"));
    cases.power = repmat(tm.loads.normalize(weights,settings.totalPower),numel(cases.time),1);
end
if (precomputed && ~folderMode && isscalar(cases) && isempty(cases.cache)) || strcmp(provider.id,'synthetic-v1')
    cases = tm.simulation.runCase(cases,provider);
end
active = 1;
sample = numel(cases(active).time);
plane = 1;
scale = settings.magnification;
locatorConfig = [];
locatorPlane = 0;
excludedPoints = zeros(0,1);
sectionEndTime = settings.endTime;
driftCache = [];
colorRegistry = reshape(string(config.materials),1,[]);
visible = cases.materials;
playing = false;
busy = false;
palette = [.06 .43 .70; .83 .32 .18; .10 .54 .42; .51 .34 .68; .62 .43 .14; .17 .54 .62];
layoutColor = [.94 .96 .98];
fig = tm.gui.lightFigure('Name','Thermomechanical Analysis','Position',[70 75 1260 790], ...
    'Color',layoutColor,'CloseRequestFcn',@closeApp);
root = uigridlayout(fig,[2 1],'RowHeight',{72,'1x'},'Padding',[16 12 16 15]);
header = uigridlayout(root,[2 3],'RowHeight',{32,22}, ...
    'ColumnWidth',{'1x','fit','fit'},'BackgroundColor',[.09 .16 .24]);
titleLabel = uilabel(header,'Text','Thermomechanical Analysis','FontSize',23, ...
    'FontWeight','bold','FontColor',[1 1 1]);
loc(titleLabel,1,1);
subtitle = uilabel(header,'Text','PIPE DEFORMATION  /  REDUCED-ORDER MODELS', ...
    'FontSize',11,'FontColor',[.70 .80 .89]);
loc(subtitle,2,1);
note = uilabel(header,'Text',char(provider.id),'FontColor',[1 1 1]);
if strcmp(provider.id,'synthetic-v1')
    note.Text = 'Synthetic provider · illustrative';
end
note.Layout.Row = [1 2];
note.Layout.Column = 2;
runButton = uibutton(header,'Text','Run active case','FontWeight','bold', ...
    'BackgroundColor',[.12 .43 .68],'FontColor',[1 1 1], ...
    'ButtonPushedFcn',@(~,~) guarded(@runActive));
runButton.Layout.Row = [1 2];
runButton.Layout.Column = 3;
if folderMode
    runButton.Text = 'Reload case';
    runButton.Layout.Row = 2;
    runButton.ButtonPushedFcn = @(~,~) guarded(@reloadStudyCase);
elseif precomputed
    runButton.Visible = 'off';
end

tabs = uitabgroup(root,'SelectionChangedFcn',@(~,~) redraw());
sectionTab = uitab(tabs,'Title','Cross Section');
caseMenu = uidropdown(header,'Tooltip','Select a load case', ...
    'ValueChangedFcn',@(~,event) guarded(@() selectStudyCase(event.Value)));
loc(caseMenu,1,3);
if ~folderMode
    caseMenu.Enable = 'off';
    runButton.Layout.Row = 2;
end

[side,body] = split(sectionTab,255,{35,28,28,28,28,28,28,32,32,58,32,24,108,27,24,72,'1x'});
sectionControls = side;
heading(side,1,'Section controls');
sectionPlane = uidropdown(side,'ValueChangedFcn',@(~,event) setPlane(event.Value));
sectionPlane.Tooltip = 'Select the Z plane';
loc(sectionPlane,2,1);
sectionScale = number(side,3,scale,[0 Inf],'Display magnification');
sectionScale.ValueChangedFcn = @(~,event) setScale(event.Value);
components = {'Delta X','Delta Y','Delta Z','Radial','Tangential','Drift X','Drift Y','Drift Z'};
historyComponent = uidropdown(side,'Items',components,'ValueChangedFcn',@(~,~) redraw());
historyComponent.ItemsData = 1:numel(components);
loc(historyComponent,4,1);
historyUnit = uidropdown(side,'Items',{'Meters (m)','Millimeters (mm)','Micrometers (µm)', ...
    'Nanometers (nm)','Picometers (pm)'}, ...
    'ItemsData',{'m','mm','µm','nm','pm'},'Value','mm','ValueChangedFcn',@(~,~) redraw());
loc(historyUnit,5,1);
waiverTime = number(side,6,settings.waiverTime,[0 Inf],'Waiver time (s)');
waiverTime.ValueChangedFcn = @(~,~) redraw();
animationStep = number(side,7,settings.animationStep,[0 Inf],'Animation step (s)');
animationStep.Tooltip = 'Seconds between frames. Enter 0 to show every recorded sample.';
sectionPlay = button(side,8,'Play time history',@playSection);
button(side,9,'Steady state / last sample',@showSteady);
steadyStatus = uilabel(side,'WordWrap','on','FontColor',[.12 .23 .36]);
loc(steadyStatus,10,1);
button(side,11,'Export section plot',@() exportPlot(sectionAx));
smallLabel(side,12,'Remote points: time plot and table');
pointChecks = uigridlayout(side,[4 3],'Padding',[0 0 0 0], ...
    'RowHeight',repmat({23},1,4),'ColumnWidth',{'1x','1x','1x'}, ...
    'ColumnSpacing',3,'RowSpacing',2);
loc(pointChecks,13,1);
pointActions = uigridlayout(side,[1 2],'Padding',[0 0 0 0],'ColumnSpacing',5);
loc(pointActions,14,1);
uibutton(pointActions,'Text','Select all','FontSize',11,'ButtonPushedFcn',@(~,~) setPlanePoints(true));
uibutton(pointActions,'Text','Select none','FontSize',11,'ButtonPushedFcn',@(~,~) setPlanePoints(false));
smallLabel(side,15,'Materials');
materialChecks = uigridlayout(side,[3 1],'Padding',[0 0 0 0],'RowSpacing',2);
loc(materialChecks,16,1);
body.RowHeight = {'1x',52,165};
sectionPlots = uigridlayout(body,[1 2],'ColumnWidth',{'3x','2x'}, ...
    'Padding',[0 0 0 0],'ColumnSpacing',10);
loc(sectionPlots,1,1);
sectionAx = makeAxes(sectionPlots);
loc(sectionAx,1,1);
rightPlots = uigridlayout(sectionPlots,[2 1],'RowHeight',{'1x','1.4x'}, ...
    'Padding',[0 0 0 0],'RowSpacing',8);
loc(rightPlots,1,2);
locatorAx = makeAxes(rightPlots);
loc(locatorAx,1,1);
historyAx = makeAxes(rightPlots);
loc(historyAx,2,1);
[sectionTime,sectionClock,sectionEndField] = timeControl(body,2,true);
pointTable = uitable(body,'ColumnName',{'Material','Remote point','dx (mm)','dy (mm)', ...
    'dz (mm)','Radial (mm)','Tangential (mm)','Temperature (K)','Rx (rad)','Ry (rad)','Rz (rad)'});
pointTable.ColumnWidth = {100,220,75,75,75,85,105,110,75,75,75};

refresh();
fig.Visible = 'on';
if folderMode
    guarded(@reloadStudyCase);
end

    function guarded(action)
        if busy
            return
        end
        try
            action();
        catch problem
            if isvalid(fig)
                uialert(fig,problem.message,'Thermomechanical Analysis');
            end
        end
    end

    function refresh()
        c = cases(active);
        ids = {cases.id};
        names = arrayfun(@(k) sprintf('%s [%d]',cases(k).name,k),1:numel(cases), ...
            'UniformOutput',false);
        for menu = caseMenu
            menu.ItemsData = [];
            menu.Items = names;
            menu.ItemsData = cellstr([ids{:}]);
            menu.Value = char(c.id);
        end
        sectionPlane.ItemsData = [];
        sectionPlane.Items = cellstr("z = "+replace(compose("%.3f",c.config.z(:)),".",",")+" m");
        sectionPlane.ItemsData = 1:numel(c.config.z);
        sectionPlane.Value = plane;
        if isfield(c,'storedWaiver')
            waiverTime.Enable = 'off';
            if isnan(c.storedWaiver)
                waiverTime.Tooltip = 'Saved drift results; waiver time not supplied.';
            else
                waiverTime.Value = c.storedWaiver;
                waiverTime.Tooltip = 'Waiver time used by the external solver.';
            end
        end
        refreshPointChecks();
        refreshMaterialChecks();
        redraw();
    end

    function redraw()
        if ~isvalid(fig)
            return
        end
        c = cases(active);
        [results,names] = tm.simulation.cached(c,provider);
        sample = min(sample,sectionLastSample(c.time));
        syncTime();
        colors = materialColors(names);
        shown = ismember(names,visible);
            g = tm.geometry.build(c.config);
            radius = max(c.config.innerDiameter/2,max(hypot(g.xyz(:,1),g.xyz(:,2))));
            limit = radius*1.24;
            for j = 1:numel(results)
                r = results{j};
                if strcmp(r.frame,'local')
                    bound = max(vecnorm(r.u,2,2),[],'all');
                else
                    bound = max(abs(r.u(:,1:2,:)),[],'all');
                end
                limit = max(limit,1.08*(radius+scale*bound));
            end
            opts = struct('vectors',false,'numbers',false,'axes',true,'point',0);
            tm.visual.section(sectionAx,c.config,results(shown),names(shown),colors(shown,:), ...
                sample,plane,scale,opts,limit);
            showPoints(results(shown),names(shown));
            if locatorPlane~=plane || ~isequaln(locatorConfig,c.config)
                tm.visual.pipe(locatorAx,c.config,[],[],[],plane);
                locatorConfig = c.config;
                locatorPlane = plane;
            end
            drawHistory(results(shown),names(shown),g,c.time(sample));
    end

    function drawHistory(results,names,g,time)
        component = historyComponent.Value;
        if component>5 && ~isempty(results)
            if all(cellfun(@(r) isfield(r,'storedDrift'),results))
                results = cellfun(@(r) r.storedDrift,results,'UniformOutput',false);
                tm.visual.sectionHistory(historyAx,results,names,plane,time,component, ...
                    historyUnit.Value,excludedPoints);
                return
            end
            if ~isfield(provider,'driftFcn') || ~isa(provider.driftFcn,'function_handle')
                historyMessage('No drift function configured');
                return
            end
            waiver = waiverTime.Value;
            [converted,failure] = resolveDrift(results,g,waiver);
            if ~isempty(failure)
                historyMessage(failure);
                return
            end
            results = converted;
        end
        tm.visual.sectionHistory(historyAx,results,names,plane,time,component, ...
            historyUnit.Value,excludedPoints);
    end

    function [converted,failure] = resolveDrift(results,g,waiver)
        if isempty(driftCache) || driftCache.waiver~=waiver || ...
                ~isequaln(driftCache.source,results)
            converted = cell(size(results));
            failure = '';
            try
                for j = 1:numel(results)
                    converted{j} = tm.simulation.driftResult(results{j},g,waiver,provider.driftFcn);
                end
            catch problem
                failure = problem.message;
            end
            driftCache = struct('source',{results},'waiver',waiver, ...
                'results',{converted},'failure',failure);
        end
        converted = driftCache.results;
        failure = driftCache.failure;
    end

    function historyMessage(message)
        legend(historyAx,'off');
        cla(historyAx);
        title(historyAx,'Drift');
        text(historyAx,0.5,0.5,message,'Units','normalized','Interpreter','none', ...
            'HorizontalAlignment','center');
    end

    function colors = materialColors(names)
        colorRegistry = union(colorRegistry,reshape(names,1,[]),'stable');
        [~,index] = ismember(names,colorRegistry);
        colors = palette(mod(index-1,size(palette,1))+1,:);
    end

    function showPoints(results,names)
        rows = cell(0,11);
        g = tm.geometry.build(cases(active).config);
        for j = 1:numel(results)
            r = results{j};
            i = find(r.plane==plane & ~ismember(r.ids,excludedPoints));
            u = tm.coordinates.globalDisplacement(r,sample);
            cylindrical = tm.coordinates.cylindrical(r.xyz,u);
            extra = nan(numel(i),4);
            if isfield(r,'temperature') && ~isempty(r.temperature)
                extra(:,1) = r.temperature(i,sample);
            end
            if isfield(r,'rotations')
                extra(:,2:4) = r.rotations(i,:,sample);
            end
            ids = r.ids(i);
            pointNames = compose("Point %d",ids);
            if isfield(g,'remotePoints')
                imported = g.remotePoints.names(ids,5);
                use = ~ismissing(imported) & strlength(imported)>0;
                pointNames(use) = imported(use);
            end
            rows = [rows;[repmat({char(names(j))},numel(i),1),cellstr(pointNames), ...
                num2cell([1000*u(i,:),1000*cylindrical(i,1:2),extra])]];
        end
        pointTable.Data = rows;
    end

    function refreshPointChecks()
        g = tm.geometry.build(cases(active).config);
        ids = g.ids(g.plane==plane);
        count = ceil(numel(ids)/3);
        delete(pointChecks.Children);
        pointChecks.RowHeight = repmat({23},1,count);
        heights = sectionControls.RowHeight;
        heights{13} = 25*count;
        sectionControls.RowHeight = heights;
        for j = 1:numel(ids)
            id = ids(j);
            angle = mod(round(rad2deg(g.theta(id))),360);
            item = uicheckbox(pointChecks,'Text',sprintf('P%d',id), ...
                'Value',~ismember(id,excludedPoints),'UserData',id, ...
                'Tooltip',sprintf('P%d / %d°',id,angle), ...
                'ValueChangedFcn',@togglePoint);
            loc(item,ceil(j/3),1+mod(j-1,3));
        end
    end

    function togglePoint(control,event)
        if event.Value
            excludedPoints(excludedPoints==control.UserData) = [];
        else
            excludedPoints(end+1,1) = control.UserData;
        end
        redraw();
    end

    function setPlanePoints(selected)
        items = pointChecks.Children;
        ids = zeros(numel(items),1);
        for k = 1:numel(items)
            items(k).Value = selected;
            ids(k) = items(k).UserData;
        end
        excludedPoints = setdiff(excludedPoints,ids);
        if ~selected
            excludedPoints = union(excludedPoints,ids);
        end
        redraw();
    end

    function refreshMaterialChecks()
        names = cases(active).materials;
        delete(materialChecks.Children);
        materialChecks.RowHeight = repmat({22},1,numel(names));
        heights = sectionControls.RowHeight;
        heights{16} = 24*numel(names);
        sectionControls.RowHeight = heights;
        for j = 1:numel(names)
            item = uicheckbox(materialChecks,'Text',char(names(j)), ...
                'Value',ismember(names(j),visible),'UserData',names(j),'ValueChangedFcn',@toggleMaterial);
            loc(item,j,1);
        end
    end

    function toggleMaterial(control,event)
        if event.Value
            visible = union(visible,control.UserData,'stable');
        else
            visible(visible==control.UserData) = [];
        end
        steadyStatus.Text = '';
        redraw();
    end

    function syncTime()
        t = cases(active).time;
        endIndex = sectionLastSample(t);
        limits = [1 max(2,endIndex)];
        if ~isequal(sectionTime.Limits,limits)
            sectionTime.Value = 1;
            sectionTime.Limits = limits;
        end
        sectionTime.Value = min(sample,endIndex);
        sectionTime.MajorTicks = unique(round(linspace(1,endIndex,min(5,endIndex))));
        sectionTime.MajorTickLabels = cellstr(compose('%.3g',t(sectionTime.MajorTicks)));
        states = {'off','on'};
        sectionTime.Enable = states{1+(endIndex>1)};
        sectionClock.Text = sprintf('%.3g s',t(min(sample,endIndex)));
        sectionEndField.Value = min(max(sectionEndTime,t(1)),t(end));
    end

    function [slider,clock,endField] = timeControl(container,row,withEnd)
        if nargin<3 || ~withEnd
            columns = {'1x',110};
        else
            columns = {'1x',70,58,76};
        end
        panel = uigridlayout(container,[1 numel(columns)],'ColumnWidth',columns, ...
            'Padding',[18 0 8 12]);
        loc(panel,row,1);
        slider = uislider(panel,'ValueChangedFcn',@(~,e) setSample(e.Value), ...
            'ValueChangingFcn',@(~,e) setSample(e.Value));
        clock = uilabel(panel,'HorizontalAlignment','right');
        endField = [];
        if numel(columns)==4
            uilabel(panel,'Text','End (s)','HorizontalAlignment','right');
            endField = uieditfield(panel,'numeric','Limits',[0 Inf], ...
                'Tooltip','Right end of the Cross Section timeline in seconds.', ...
                'ValueChangedFcn',@(~,event) setSectionEnd(event.Value));
        end
    end

    function last = sectionLastSample(t)
        limit = min(max(sectionEndTime,t(1)),t(end));
        last = find(t<=limit+8*eps(limit),1,'last');
    end

    function setSectionEnd(value)
        playing = false;
        t = cases(active).time;
        sectionEndTime = min(max(value,t(1)),t(end));
        setSample(min(sample,sectionLastSample(t)));
    end

    function setSample(value)
        steadyStatus.Text = '';
        sample = min(numel(cases(active).time),max(1,round(value)));
        redraw();
    end

    function setPlane(value)
        steadyStatus.Text = '';
        plane = value;
        sectionPlane.Value = value;
        refreshPointChecks();
        redraw();
    end

    function setScale(value)
        scale = value;
        sectionScale.Value = value;
        redraw();
    end

    function reloadStudyCase()
        selectStudyCase(cases(active).id);
    end

    function selectStudyCase(id)
        index = find([cases.id]==string(id),1);
        assert(~isempty(index),'Unknown load case.');
        try
            loaded = tm.io.readStudyCase(cases(index),settings.units);
        catch problem
            caseMenu.Value = char(cases(active).id);
            rethrow(problem);
        end
        previous = cases(active).materials;
        cases(index) = loaded;
        changeCase(id,previous);
    end

    function changeCase(id,previous)
        if nargin<2
            previous = cases(active).materials;
        end
        playing = false;
        active = find([cases.id]==string(id),1);
        names = cases(active).materials;
        visible = union(intersect(visible,names,'stable'),setdiff(names,previous,'stable'),'stable');
        sample = numel(cases(active).time);
        plane = 1;
        fig.UserData = [];
        refresh();
    end

    function runActive()
        busy = true;
        cleanup = onCleanup(@unlock);
        d = uiprogressdlg(fig,'Title','Simulation','Message','Resolving material results', ...
            'Indeterminate','on');
        closeDialog = onCleanup(@() delete(d));
        cases(active) = tm.simulation.runCase(cases(active),provider);
        refresh();
    end

    function showSteady()
        c = cases(active);
        [results,names] = tm.simulation.cached(c,provider);
        results = results(ismember(names,visible));
        if isempty(results)
            steadyStatus.Text = 'No material results available for this case.';
            return
        end
        playing = false;
        [ok,span] = tm.analysis.steadyTail(results,plane,1e-8,4);
        sectionEndTime = Inf;
        setSample(numel(c.time));
        if ok
            steadyStatus.Text = 'Steady within 0.01 µm across the last 4 samples.';
        elseif isnan(span)
            steadyStatus.Text = 'Last sample shown. At least 4 samples are needed to check steady state.';
        else
            steadyStatus.Text = sprintf('Last sample shown; not steady (tail change %.3g µm).',1e6*span);
        end
    end

    function playSection()
        animate(sectionTab,sectionPlay);
    end

    function animate(targetTab,playButton)
        if playing
            playing = false;
            return
        end
        playing = true;
        playButton.Text = 'Stop animation';
        cleanup = onCleanup(@() resetAnimation(playButton));
        caseId = cases(active).id;
        t = cases(active).time;
        last = sectionLastSample(t);
        first = 1;
        if sample<last
            first = sample;
        end
        frames = tm.visual.animationFrames(t,first,last,animationStep.Value);
        for k = frames
            if ~playing || ~isvalid(fig) || tabs.SelectedTab~=targetTab || cases(active).id~=caseId
                break
            end
            setSample(k);
            drawnow;
            pause(.08);
        end
    end

    function resetAnimation(playButton)
        playing = false;
        if isvalid(fig)
            playButton.Text = 'Play time history';
        end
    end

    function exportPlot(ax)
        [file,folder] = uiputfile({'*.png','PNG image';'*.pdf','PDF document'; ...
            '*.svg','SVG vector graphic'},'Export plot');
        if ~isequal(file,0)
            destination = fullfile(folder,file);
            [~,~,ext] = fileparts(file);
            if strcmpi(ext,'.svg')
                try
                    exportgraphics(ax,destination,'ContentType','vector');
                catch problem
                    error('SVG export is unavailable for this axes or MATLAB release. %s',problem.message);
                end
            else
                exportgraphics(ax,destination);
            end
        end
    end

    function unlock()
        busy = false;
    end

    function closeApp(~,~)
        if busy
            return
        end
        playing = false;
        delete(fig);
    end

    function h = button(container,row,value,callback)
        h = uibutton(container,'Text',value,'ButtonPushedFcn',@(~,~) guarded(callback));
        loc(h,row,1);
    end
end

function [side,body] = split(tab,width,rows)
grid = uigridlayout(tab,[1 2],'ColumnWidth',{width,'1x'},'Padding',[9 10 9 10]);
side = uigridlayout(grid,[numel(rows) 1],'RowHeight',rows, ...
    'Padding',[11 8 11 8],'Scrollable','on','BackgroundColor',[.93 .95 .97]);
body = uigridlayout(grid,[1 1],'Padding',[4 3 4 3]);
end

function heading(container,row,value)
h = uilabel(container,'Text',value,'FontSize',17,'FontWeight','bold', ...
    'FontColor',[.12 .23 .36]);
loc(h,row,1);
end

function smallLabel(container,row,value)
h = uilabel(container,'Text',value,'WordWrap','on','FontColor',[.28 .36 .45]);
loc(h,row,1);
end

function h = number(container,row,value,bounds,hint)
g = uigridlayout(container,[1 2],'ColumnWidth',{'1x',75},'Padding',[0 0 0 0]);
loc(g,row,1);
uilabel(g,'Text',hint);
h = uieditfield(g,'numeric','Value',value,'Limits',bounds,'Tooltip',hint);
end

function h = makeAxes(container)
ink = [.12 .18 .25];
h = uiaxes(container,'FontSize',11,'Box','on','Color',[1 1 1], ...
    'XColor',ink,'YColor',ink,'ZColor',ink);
end

function loc(h,row,col)
h.Layout.Row = row;
h.Layout.Column = col;
end

