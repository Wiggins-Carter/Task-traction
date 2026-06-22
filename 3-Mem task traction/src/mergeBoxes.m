function out = mergeBoxes(boxes, scale)
if isempty(boxes)
    out = zeros(0,4);
    return;
end
if nargin < 2 || scale <= 0
    out = boxes;
    return;
end
cellW = median(boxes(:,3));
cellH = median(boxes(:,4));
limit = hypot(cellW, cellH) * scale;
centers = [boxes(:,1) + boxes(:,3)/2, boxes(:,2) + boxes(:,4)/2];
used = false(size(boxes,1),1);
out = zeros(0,4);
for i = 1:size(boxes,1)
    if used(i), continue; end
    group = i; used(i) = true; changed = true;
    while changed
        changed = false;
        for j = 1:size(boxes,1)
            if used(j), continue; end
            d = sqrt(sum((centers(group,:) - centers(j,:)).^2, 2));
            if any(d <= limit)
                group(end+1) = j; %#ok<AGROW>
                used(j) = true;
                changed = true;
            end
        end
    end
    b = boxes(group,:);
    x1 = min(b(:,1)); y1 = min(b(:,2));
    x2 = max(b(:,1) + b(:,3));
    y2 = max(b(:,2) + b(:,4));
    out(end+1,:) = [x1 y1 x2-x1 y2-y1]; %#ok<AGROW>
end
end
