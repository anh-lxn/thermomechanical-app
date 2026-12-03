function file = saveDemoStudyCase()
%SAVEDEMOSTUDYCASE Create a fictional results.mat for testing folder mode.
root = fileparts(fileparts(mfilename('fullpath')));
folder = fullfile(root,'loadcases','Demo Load Case');
file = fullfile(folder,'results.mat');
assert(~isfile(file),'Demo file already exists: %s',file);
if ~isfolder(folder)
    mkdir(folder);
end
[outputs,~,power] = demoOutputTables();
names = fieldnames(outputs);
waiverSeconds = 10;
for j = 1:numel(names)
    tt = outputs.(names{j});
    tt = tt(tt.Properties.RowTimes>=seconds(waiverSeconds),:);
    % Fictional transformed displacement channels, not a drift algorithm.
    use = startsWith(string(tt.Properties.VariableNames),["dof:x,","dof:y,","dof:z,"]);
    tt{:,use} = 0.1*tt{:,use};
    drifts.(names{j}) = tt;
end
save(file,'outputs','drifts','power','waiverSeconds','-v7.3');
end
