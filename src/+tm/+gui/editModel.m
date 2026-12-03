function editModel(parent,c,apply,lockMaterials)
fig = tm.gui.lightFigure('Name','Pipe model configuration','WindowStyle','modal', ...
    'Position',parent.Position+[120 25 -250 -40]);
layout = uigridlayout(fig,[8 2],'ColumnWidth',{235,'1x'}, ...
    'RowHeight',{30,30,30,30,'1x','1x',36,34});
d = uieditfieldAt(layout,1,'Inner diameter (m)',c.innerDiameter);
D = uieditfieldAt(layout,2,'Outer diameter (m)',c.outerDiameter);
L = uieditfieldAt(layout,3,'Length (m)',c.length);
label(layout,4,'Plane positions (m)');
z = uieditfield(layout,'Value',num2str(c.z(:).'));
place(z,4,2);
label(layout,5,'Angles (°), one plane per line');
angles = uitextarea(layout,'Value',cellfun(@(v) num2str(v(:).'),c.angles(:),'UniformOutput',false));
place(angles,5,2);
if isfield(c,'remotePoints')
    z.Editable = 'off';
    angles.Editable = 'off';
    z.Tooltip = 'Positions are defined by the imported remote point CSV.';
    angles.Tooltip = z.Tooltip;
end
label(layout,6,'Heaters: center°, width°, z start, z end');
heaters = uitextarea(layout,'Value',cellstr(compose('%.17g %.17g %.17g %.17g',c.heaters)));
place(heaters,6,2);
label(layout,7,'Materials (comma-separated names)');
materials = uieditfield(layout,'Value',strjoin(c.materials,', '));
place(materials,7,2);
if nargin>=4 && lockMaterials
    materials.Editable = 'off';
    materials.Tooltip = 'Material names come from the supplied model configuration.';
end
uibutton(layout,'Text','Cancel','ButtonPushedFcn',@(~,~) delete(fig));
uibutton(layout,'Text','Apply configuration','ButtonPushedFcn',@(~,~) submit());
fig.Visible = 'on';

    function submit()
        try
            config = struct('innerDiameter',d.Value,'outerDiameter',D.Value,'length',L.Value, ...
                'z',numbers(z.Value),'angles',{cellfun(@numbers,cellstr(string(angles.Value)), ...
                'UniformOutput',false)},'heaters',vertcatHeaters(heaters.Value), ...
                'materials',strtrim(split(string(materials.Value),',')).');
            if isfield(c,'centeredAxial')
                config.centeredAxial = c.centeredAxial;
            end
            if isfield(c,'heaterNames') && size(config.heaters,1)==size(c.heaters,1)
                config.heaterNames = c.heaterNames;
            end
            if isfield(c,'remotePoints')
                config.z = c.z;
                config.angles = c.angles;
                config.remotePoints = c.remotePoints;
            end
            tm.geometry.build(config);
            apply(config);
            delete(fig);
        catch problem
            uialert(fig,problem.message,'Invalid configuration');
        end
    end
end

function v = numbers(value)
v = str2double(regexp(strtrim(char(value)),'[,\s]+','split'));
end

function matrix = vertcatHeaters(lines)
cells = cellfun(@numbers,cellstr(string(lines)),'UniformOutput',false);
matrix = vertcat(cells{:});
end

function field = uieditfieldAt(layout,row,title,value)
label(layout,row,title);
field = uieditfield(layout,'numeric','Value',value);
place(field,row,2);
end

function label(layout,row,value)
h = uilabel(layout,'Text',value,'WordWrap','on');
place(h,row,1);
end

function place(control,row,col)
control.Layout.Row = row;
control.Layout.Column = col;
end
