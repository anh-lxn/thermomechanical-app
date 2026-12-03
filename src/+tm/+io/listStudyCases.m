function [cases,provider] = listStudyCases(folder,geometry)
%LISTSTUDYCASES Discover case names without loading any result files.
assert(isfolder(folder),'Load case folder not found: %s',folder);
listing = dir(folder);
listing = listing([listing.isdir] & ~startsWith(string({listing.name}),"."));
assert(~isempty(listing),'No load case subfolders found in %s.',folder);
entries = cell(1,numel(listing));
for k = 1:numel(listing)
    c = tm.loads.newCase(listing(k).name,geometry);
    c.studyFolder = fullfile(listing(k).folder,listing(k).name);
    c.powerKnown = false;
    c.storedWaiver = NaN;
    entries{k} = c;
end
cases = [entries{:}];
provider = struct('id',"Timetable results (precomputed)",'linearZeroState',false,'run',@noSimulation);
end

function out = noSimulation(varargin)
out = [];
error('These results are read-only. Run the external solver and replace results.mat.');
end
