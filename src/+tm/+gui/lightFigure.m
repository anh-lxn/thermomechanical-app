function fig = lightFigure(varargin)
%LIGHTFIGURE Keep the app's light palette independent of MATLAB preferences.
fig = uifigure(varargin{:},'Visible','off');
if isprop(fig,'Theme')
    fig.Theme = "light";
end
end
