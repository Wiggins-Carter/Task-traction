function out = mergeBoxUnion(boxes, imageSize)
boxes = double(boxes);
if isempty(boxes)
    out = zeros(0,4);
    return;
end
valid = boxes(:,3) > 0 & boxes(:,4) > 0 & all(isfinite(boxes), 2);
boxes = boxes(valid,:);
if isempty(boxes)
    out = zeros(0,4);
    return;
end
x1 = max(0, min(boxes(:,1)));
y1 = max(0, min(boxes(:,2)));
x2 = min(imageSize(2), max(boxes(:,1) + boxes(:,3)));
y2 = min(imageSize(1), max(boxes(:,2) + boxes(:,4)));
out = round([x1 y1 x2-x1 y2-y1]);
end
