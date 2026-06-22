function mask = boxesToMask(boxes, imageSize)
mask = false(imageSize(1), imageSize(2));
if isempty(boxes)
    return;
end
H = imageSize(1);
W = imageSize(2);
boxes = round(double(boxes));
for i = 1:size(boxes, 1)
    x1 = max(1, boxes(i, 1) + 1);
    y1 = max(1, boxes(i, 2) + 1);
    x2 = min(W, boxes(i, 1) + boxes(i, 3));
    y2 = min(H, boxes(i, 2) + boxes(i, 4));
    if x2 >= x1 && y2 >= y1
        mask(y1:y2, x1:x2) = true;
    end
end
end
