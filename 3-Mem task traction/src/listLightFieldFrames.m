function [s0Files, dopFiles] = listLightFieldFrames(s0Folder, dopFolder, frameCfg)
s0All = numberedImages(s0Folder);
dopAll = numberedImages(dopFolder);
n = min(numel(s0All), numel(dopAll));
idx = frameCfg.startIndex:frameCfg.interval:min(frameCfg.endIndex, n);
s0Files = s0All(idx);
dopFiles = dopAll(idx);
end

function files = numberedImages(folderPath)
if ~exist(folderPath, 'dir')
    error('Folder not found: %s', folderPath);
end
exts = {'*.jpg','*.jpeg','*.png','*.bmp','*.tif','*.tiff'};
items = [];
for i = 1:numel(exts)
    items = [items; dir(fullfile(folderPath, exts{i}))]; %#ok<AGROW>
end
if isempty(items)
    files = {};
    return;
end
names = {items.name};
nums = nan(numel(names), 1);
for i = 1:numel(names)
    token = regexp(names{i}, '\d+', 'match', 'once');
    if ~isempty(token)
        nums(i) = str2double(token);
    else
        nums(i) = i;
    end
end
[~, order] = sortrows([nums(:), (1:numel(nums)).']);
names = names(order);
files = cellfun(@(x) fullfile(folderPath, x), names, 'UniformOutput', false);
end
